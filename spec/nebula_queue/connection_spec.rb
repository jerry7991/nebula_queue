# frozen_string_literal: true

RSpec.describe NebulaQueue::Connection, :redis do
  describe '.pool' do
    it 'memoises a ConnectionPool instance' do
      pool = described_class.pool
      expect(pool).to be_a(ConnectionPool)
      expect(described_class.pool).to equal(pool)
    end

    it 'hands out working Redis clients' do
      reply = described_class.pool.with { |conn| conn.ping }
      expect(reply).to eq('PONG')
    end

    it 'uses the configured pool_size' do
      NebulaQueue.configure { |c| c.pool_size = 3 }
      described_class.reset!
      expect(described_class.pool.size).to eq(3)
    end
  end

  describe '.reset!' do
    it 'discards the cached pool so the next call builds a new one' do
      first = described_class.pool
      described_class.reset!
      second = described_class.pool

      expect(second).not_to equal(first)
    end

    it 'is safe to call when no pool exists yet' do
      described_class.reset!
      expect { described_class.reset! }.not_to raise_error
    end
  end
end
