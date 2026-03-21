# frozen_string_literal: true

require 'time'

module NebulaQueue
  # Dispatcher is responsible for pushing jobs onto Redis queues.
  #
  # It serialises the job payload to JSON and writes it to a Redis list
  # using LPUSH.  The worker process pops from the other end (BRPOP) so
  # jobs are processed in FIFO order.
  #
  # Usage:
  #   # Enqueue immediately
  #   NebulaQueue::Dispatcher.enqueue(SendEmailWorker, user_id: 42, template: "welcome")
  #
  #   # Enqueue onto an explicit queue (overrides the worker's declared queue)
  #   NebulaQueue::Dispatcher.enqueue(SendEmailWorker, { user_id: 42 }, queue: "critical")
  module Dispatcher
    QUEUE_KEY_PREFIX = 'nebula_queue:queue:'

    class << self
      # Push a job for +worker_class+ onto its Redis queue.
      #
      # @param worker_class [Class]  a class that includes NebulaQueue::Worker
      # @param args         [Hash]   keyword arguments forwarded to #perform
      # @param queue        [String] override the worker's declared queue name
      # @return             [String] Redis list key the job was pushed to
      def enqueue(worker_class, args = {}, queue: nil)
        validate_worker!(worker_class)

        queue_name = queue || worker_class.queue
        payload    = build_payload(worker_class, args)
        redis_key  = queue_key(queue_name)

        NebulaQueue.redis { |conn| conn.lpush(redis_key, JSON.generate(payload)) }

        redis_key
      end

      # Return the canonical Redis list key for a given queue name.
      #
      # @param  queue_name [String]
      # @return [String]
      def queue_key(queue_name)
        "#{QUEUE_KEY_PREFIX}#{queue_name}"
      end

      private

      def build_payload(worker_class, args)
        {
          'job' => worker_class.nebula_job_name,
          'queue' => worker_class.queue,
          'args' => args,
          'enqueued_at' => Time.now.utc.iso8601,
          'retry_count' => 0
        }
      end

      def validate_worker!(klass)
        return if klass.is_a?(Class) && klass.ancestors.include?(NebulaQueue::Worker)

        raise ArgumentError,
              "#{klass.inspect} does not include NebulaQueue::Worker"
      end
    end
  end
end
