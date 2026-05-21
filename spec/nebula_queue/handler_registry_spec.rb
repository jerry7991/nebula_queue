# frozen_string_literal: true

RSpec.describe NebulaQueue::HandlerRegistry do
  let(:worker) { Class.new }

  describe '.register / .lookup' do
    it 'stores and retrieves a class by name' do
      described_class.register('SendEmail', worker)
      expect(described_class.lookup('SendEmail')).to equal(worker)
    end

    it 'returns nil for unknown names' do
      expect(described_class.lookup('NopeWorker')).to be_nil
    end

    it 'allows the same class to be registered twice (idempotent)' do
      described_class.register('SendEmail', worker)
      expect { described_class.register('SendEmail', worker) }.not_to raise_error
    end

    it 'raises when a different class tries to claim the same name' do
      described_class.register('SendEmail', worker)
      other = Class.new

      expect { described_class.register('SendEmail', other) }
        .to raise_error(ArgumentError, /already taken/)
    end
  end

  describe '.lookup!' do
    it 'returns the class when registered' do
      described_class.register('SendEmail', worker)
      expect(described_class.lookup!('SendEmail')).to equal(worker)
    end

    it 'raises NebulaQueue::Error when missing' do
      expect { described_class.lookup!('Ghost') }
        .to raise_error(NebulaQueue::Error, /No handler registered/)
    end
  end

  describe '.all' do
    it 'returns a duplicate snapshot, not the live registry' do
      described_class.register('SendEmail', worker)
      snapshot = described_class.all
      snapshot['Tampered'] = Class.new

      expect(described_class.lookup('Tampered')).to be_nil
    end
  end

  describe '.clear!' do
    it 'removes every registration' do
      described_class.register('SendEmail', worker)
      described_class.clear!
      expect(described_class.all).to eq({})
    end
  end
end
