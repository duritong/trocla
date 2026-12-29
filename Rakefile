# frozen_string_literal: true

require 'bundler/setup' rescue LoadError
require 'rspec/core/rake_task'
require 'rdoc/task'
require_relative 'lib/trocla/version'
require 'bundler/gem_tasks'

# Trocla uses unprefixed release tags (e.g. 0.12.0 rather than v0.12.0).
# Without this, `rake release` inside rubygems/release-gem looks for `v0.12.0`,
# tries to create/push it from a detached tag checkout, and fails pushing `refs/heads/HEAD`.
def (Bundler::GemHelper.instance).version_tag
  version.to_s
end

RSpec::Core::RakeTask.new(:spec) do |t|
  t.pattern = 'spec/**/*_spec.rb'
end

task default: :spec

RDoc::Task.new do |rdoc|
  version = Trocla::VERSION::STRING
  rdoc.rdoc_dir = 'rdoc'
  rdoc.title = "trocla #{version}"
  rdoc.rdoc_files.include('README*')
  rdoc.rdoc_files.include('lib/**/*.rb')
end

desc 'Run tests'
task :test => :spec
