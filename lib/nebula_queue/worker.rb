# frozen_string_literal: true

module NebulaQueue
  # Including NebulaQueue::Worker turns any plain Ruby class into a
  # background-job handler.
  #
  # Usage:
  #   class SendEmailWorker
  #     include NebulaQueue::Worker
  #
  #     queue_as :mailer          # optional — defaults to NebulaQueue.configuration.default_queue
  #     job_name "send_email"     # optional — defaults to the class name
  #
  #     def perform(user_id:, template:)
  #       # … your logic here …
  #     end
  #   end
  module Worker
    def self.included(base)
      base.extend(ClassMethods)

      # Self-register with the HandlerRegistry the moment the module is included.
      # The name used for registration can be overridden via `job_name`.
      base.instance_variable_set(:@nebula_queue_name, base.name)
      base.instance_variable_set(:@nebula_queue_queue, nil) # resolved lazily

      HandlerRegistry.register(base.name, base)
      puts "Registering #{base.name} with HandlerRegistry"
    end

    # ---------------------------------------------------------------------------
    # Class-level DSL
    # ---------------------------------------------------------------------------
    module ClassMethods
      # Declare which queue this worker consumes from.
      #
      # @param queue_name [String, Symbol]
      def queue_as(queue_name)
        @nebula_queue_queue = queue_name.to_s
      end

      # Override the string key used for HandlerRegistry registration.
      # Must be called *before* the class is fully loaded so the registry
      # entry is correct from the start.
      #
      # @param name [String]
      def job_name(name)
        old_name = @nebula_queue_name
        @nebula_queue_name = name.to_s

        # Re-register under the new name (keeps old entry for safety).
        HandlerRegistry.register(@nebula_queue_name, self)
        HandlerRegistry.register(old_name, self) if old_name
      end

      # The resolved queue name — falls back to the gem-wide default.
      def queue
        @nebula_queue_queue || NebulaQueue.configuration.default_queue
      end

      # The resolved job identifier stored in Redis payloads.
      def nebula_job_name
        @nebula_queue_name
      end
    end

    # ---------------------------------------------------------------------------
    # Instance interface
    # ---------------------------------------------------------------------------

    # Subclasses MUST implement `perform`.
    # Raising NotImplementedError here gives a clear message when they forget.
    def perform(**)
      raise NotImplementedError,
            "#{self.class}#perform is not implemented. " \
            'Define `def perform(**args)` in your worker.'
    end
  end
end
