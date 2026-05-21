# frozen_string_literal: true

RSpec.describe NebulaQueue::Dispatcher, :redis do
  def define_worker(const_name, &body)
    klass = Class.new
    Object.const_set(const_name, klass)
    silence_stdout { klass.include(NebulaQueue::Worker) }
    klass.class_eval(&body) if body
    klass
  end

  after(:each) do
    %i[NQDispatchSpecWorker NQDispatchSpecMailerWorker].each do |c|
      Object.send(:remove_const, c) if Object.const_defined?(c)
    end
  end

  describe '.queue_key' do
    it 'namespaces the queue name with the gem prefix' do
      expect(described_class.queue_key('default'))
        .to eq('nebula_queue:queue:default')
    end
  end

  describe '.enqueue' do
    let!(:worker) do
      define_worker(:NQDispatchSpecWorker) do
        queue_as :emails
        def perform(user_id:); end
      end
    end

    it 'returns the redis key it pushed to' do
      key = described_class.enqueue(worker, { user_id: 42 })
      expect(key).to eq('nebula_queue:queue:emails')
    end

    it 'LPUSHes a JSON payload onto the correct list' do
      described_class.enqueue(worker, { user_id: 42 })

      raw = NebulaQueue.redis { |r| r.lrange('nebula_queue:queue:emails', 0, -1) }
      expect(raw.size).to eq(1)

      payload = JSON.parse(raw.first)
      expect(payload).to include(
        'job'         => 'NQDispatchSpecWorker',
        'queue'       => 'emails',
        'args'        => { 'user_id' => 42 },
        'retry_count' => 0
      )
      expect(payload['enqueued_at']).to match(/\A\d{4}-\d{2}-\d{2}T/)
    end

    it 'honours an explicit queue: override' do
      key = described_class.enqueue(worker, { user_id: 1 }, queue: 'critical')

      expect(key).to eq('nebula_queue:queue:critical')
      raw = NebulaQueue.redis { |r| r.lrange('nebula_queue:queue:critical', 0, -1) }
      expect(raw.size).to eq(1)
    end

    it 'raises ArgumentError when the class does not include Worker' do
      bad = Class.new
      expect { described_class.enqueue(bad, { user_id: 1 }) }
        .to raise_error(ArgumentError, /does not include NebulaQueue::Worker/)
    end

    it 'preserves FIFO order across multiple enqueues' do
      described_class.enqueue(worker, { user_id: 1 })
      described_class.enqueue(worker, { user_id: 2 })
      described_class.enqueue(worker, { user_id: 3 })

      # BRPOP pops from the tail — i.e. the oldest job first.
      _, first  = NebulaQueue.redis { |r| r.brpop('nebula_queue:queue:emails', timeout: 1) }
      _, second = NebulaQueue.redis { |r| r.brpop('nebula_queue:queue:emails', timeout: 1) }
      _, third  = NebulaQueue.redis { |r| r.brpop('nebula_queue:queue:emails', timeout: 1) }

      expect(JSON.parse(first)['args']).to  eq('user_id' => 1)
      expect(JSON.parse(second)['args']).to eq('user_id' => 2)
      expect(JSON.parse(third)['args']).to  eq('user_id' => 3)
    end

    it 'uses the gem-wide default queue when the worker did not declare one' do
      define_worker(:NQDispatchSpecMailerWorker) do
        def perform(**); end
      end
      NebulaQueue.configure { |c| c.default_queue = 'global_default' }

      key = described_class.enqueue(NQDispatchSpecMailerWorker, { x: 1 })
      expect(key).to eq('nebula_queue:queue:global_default')
    end
  end
end
