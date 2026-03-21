require_relative 'lib/nebula_queue/version'

Gem::Specification.new do |spec|
  spec.name          = 'nebula_queue'
  spec.version       = NebulaQueue::VERSION
  spec.authors       = ['jerry7991']
  spec.summary       = 'A background job processing gem, inspired by Sidekiq — with extra features.'
  spec.description   = 'NebulaQueue is a Redis-backed background job processor with a flexible worker/Dispatcher architecture.'
  spec.license       = 'MIT'

  spec.required_ruby_version = '>= 3.0.0'

  spec.files         = Dir['lib/**/*', 'bin/**/*', 'README.md', 'nebula_queue.gemspec']
  spec.bindir        = 'bin'
  spec.executables   = ['nebula_queue_worker']
  spec.require_paths = ['lib']

  spec.add_dependency 'connection_pool', '~> 2.4'
  spec.add_dependency 'redis', '~> 5.0'

  spec.add_development_dependency 'rspec', '~> 3.12'
  spec.add_development_dependency 'rubocop', '~> 1.60'
end
