# frozen_string_literal: true

module NebulaQueue
  # HandlerRegistry is the central map of job-class-name → Ruby class.
  #
  # Workers register themselves here when they include NebulaQueue::Worker.
  # The Dispatcher looks up the correct class here at execution time so that
  # job dispatch never relies on `const_get` with un-validated strings.
  module HandlerRegistry
    @registry = {}

    class << self
      # Register a handler class under the given name.
      #
      # @param name  [String] canonical name stored in the job payload
      # @param klass [Class]  the worker class that handles this job type
      # @raise [ArgumentError] if a different class is already registered under name
      def register(name, klass)
        existing = @registry[name]

        if existing && existing != klass
          raise ArgumentError,
                "Cannot register #{klass} as '#{name}': already taken by #{existing}"
        end

        @registry[name] = klass
      end

      # Look up a handler class by name.
      #
      # @param name [String]
      # @return [Class, nil]
      def lookup(name)
        @registry[name]
      end

      # Look up a handler and raise if it is unknown.
      #
      # @param name [String]
      # @return [Class]
      # @raise [NebulaQueue::Error]
      def lookup!(name)
        lookup(name) ||
          raise(NebulaQueue::Error, "No handler registered for job type '#{name}'")
      end

      # Full snapshot of the registry (read-only copy).
      def all
        @registry.dup
      end

      # Remove all registrations — intended for use in test suites only.
      def clear!
        @registry.clear
      end
    end
  end
end
