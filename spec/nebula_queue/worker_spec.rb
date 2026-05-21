# frozen_string_literal: true

RSpec.describe NebulaQueue::Worker do
  # Builds a named worker class on the fly. The constant name has to be
  # unique-ish so re-runs of the same spec don't collide on the registry.
  def define_worker(const_name, &body)
    klass = Class.new
    Object.const_set(const_name, klass)
    silence_stdout { klass.include(described_class) }
    klass.class_eval(&body) if body
    klass
  end

  after(:each) do
    %i[NQSpecBasicWorker NQSpecMailerWorker NQSpecRenamedWorker
       NQSpecMissingPerformWorker].each do |c|
      Object.send(:remove_const, c) if Object.const_defined?(c)
    end
  end

  describe 'inclusion side effects' do
    it 'registers the class under its constant name' do
      klass = define_worker(:NQSpecBasicWorker)
      expect(NebulaQueue::HandlerRegistry.lookup('NQSpecBasicWorker')).to equal(klass)
    end

    it 'exposes the registered job name via .nebula_job_name' do
      klass = define_worker(:NQSpecBasicWorker)
      expect(klass.nebula_job_name).to eq('NQSpecBasicWorker')
    end
  end

  describe '.queue_as' do
    it 'sets the queue this worker consumes from' do
      klass = define_worker(:NQSpecMailerWorker) { queue_as :mailer }
      expect(klass.queue).to eq('mailer')
    end

    it 'falls back to the gem-wide default_queue when not declared' do
      NebulaQueue.configure { |c| c.default_queue = 'fallback' }
      klass = define_worker(:NQSpecBasicWorker)
      expect(klass.queue).to eq('fallback')
    end
  end

  describe '.job_name' do
    it 're-registers the class under the new name' do
      klass = define_worker(:NQSpecRenamedWorker) { job_name 'send_email' }

      expect(NebulaQueue::HandlerRegistry.lookup('send_email')).to equal(klass)
      expect(klass.nebula_job_name).to eq('send_email')
    end

    it 'keeps the original constant-name registration for safety' do
      define_worker(:NQSpecRenamedWorker) { job_name 'send_email' }
      expect(NebulaQueue::HandlerRegistry.lookup('NQSpecRenamedWorker'))
        .to equal(NQSpecRenamedWorker)
    end
  end

  describe '#perform' do
    it 'raises NotImplementedError when the subclass forgets to define it' do
      klass = define_worker(:NQSpecMissingPerformWorker)
      expect { klass.new.perform(x: 1) }
        .to raise_error(NotImplementedError, /not implemented/)
    end

    it 'runs the subclass implementation when defined' do
      klass = define_worker(:NQSpecBasicWorker) do
        def perform(name:); "hi #{name}"; end
      end
      expect(klass.new.perform(name: 'Anup')).to eq('hi Anup')
    end
  end
end
