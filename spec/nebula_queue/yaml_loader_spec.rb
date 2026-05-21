# frozen_string_literal: true

RSpec.describe NebulaQueue::YamlLoader do
  let(:config) { NebulaQueue::Configuration.new }

  def with_yml(contents)
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, 'nebula_queue.yml'), contents)
      silence_stdout { yield dir }
    end
  end

  it 'is a no-op when the file does not exist' do
    Dir.mktmpdir do |dir|
      expect { described_class.load!(config, root: dir) }
        .not_to change { [config.redis_url, config.default_queue, config.max_retries] }
    end
  end

  it 'applies every supported key' do
    yml = <<~YML
      redis_url: redis://yaml-host:6380/2
      pool_size: 8
      pool_timeout: 2.5
      default_queue: mailer
      max_retries: 7
      worker_paths:
        - app/workers
        - lib/jobs
    YML

    with_yml(yml) do |dir|
      described_class.load!(config, root: dir)
    end

    expect(config.redis_url).to eq('redis://yaml-host:6380/2')
    expect(config.pool_size).to eq(8)
    expect(config.pool_timeout).to eq(2.5)
    expect(config.default_queue).to eq('mailer')
    expect(config.max_retries).to eq(7)
    expect(config.worker_paths).to eq(['app/workers', 'lib/jobs'])
  end

  it 'evaluates ERB inside the YAML' do
    ENV['NEBULA_SPEC_REDIS'] = 'redis://erb-host:9999/4'
    yml = "redis_url: <%= ENV['NEBULA_SPEC_REDIS'] %>\n"

    with_yml(yml) do |dir|
      described_class.load!(config, root: dir)
    end

    expect(config.redis_url).to eq('redis://erb-host:9999/4')
  ensure
    ENV.delete('NEBULA_SPEC_REDIS')
  end

  it 'leaves defaults untouched for absent keys' do
    with_yml("default_queue: only_this\n") do |dir|
      described_class.load!(config, root: dir)
    end

    expect(config.default_queue).to eq('only_this')
    expect(config.max_retries).to eq(3)
    expect(config.worker_paths).to eq([])
  end

  it 'ignores worker_paths when the list is empty or all blank' do
    with_yml("worker_paths: []\n") do |dir|
      described_class.load!(config, root: dir)
    end
    expect(config.worker_paths).to eq([])

    with_yml("worker_paths:\n  - ''\n  - ''\n") do |dir|
      described_class.load!(config, root: dir)
    end
    expect(config.worker_paths).to eq([])
  end

  it 'tolerates an empty YAML file' do
    with_yml('') do |dir|
      expect { described_class.load!(config, root: dir) }.not_to raise_error
    end
    expect(config.default_queue).to eq('default')
  end
end
