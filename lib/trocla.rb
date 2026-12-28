require 'trocla/version'
require 'trocla/util'
require 'trocla/crypt'
require 'trocla/formats'
require 'trocla/encryptions'
require 'trocla/stores'
require 'trocla/hooks'

# Trocla class
class Trocla
  class << self
    def default_config_template
      @default_config_template ||= begin
        require 'yaml'
        file = File.expand_path(File.join(File.dirname(__FILE__), 'trocla', 'default_config.yaml'))
        load_yaml(File.read(file))
      end
    end

    def load_yaml(content)
      require 'yaml'
      YAML.respond_to?(:unsafe_load) ? YAML.unsafe_load(content) : YAML.load(content)
    end
  end

  def initialize(config_file = nil)
    if config_file
      @config_file = File.expand_path(config_file)
    elsif File.exist?(def_config_file = File.expand_path('~/.troclarc.yaml')) || File.exist?(def_config_file = File.expand_path('/etc/troclarc.yaml'))
      @config_file = def_config_file
    end
    @format_cache = {}
    @format_mutex = Mutex.new
    @init_mutex = Monitor.new
  end

  def self.open(config_file = nil)
    trocla = Trocla.new(config_file)

    if block_given?
      yield trocla
      trocla.close
    else
      trocla
    end
  end

  def password(key, format, options={})
    options = options.dup
    # respect a default profile, but let the
    # profiles win over the default options
    options['profiles'] ||= config['options']['profiles']
    options = merge_profiles(options['profiles']).merge(options) if options['profiles']
    options = config['options'].merge(options)

    raise "Format #{format} is not supported! Supported formats: #{Trocla::Formats.all.join(', ')}" unless Trocla::Formats::available?(format)

    unless (password = get_password(key, format, options)).nil?
      return password
    end

    if format == 'plain'
      raise "Password must be present as plaintext if you don't want a random password" unless options['random']

      plain_pwd = Trocla::Util.random_str(options['length'].to_i, options['charset'])
      pwd = self.formats('plain').format(plain_pwd, options)
      return set_password_if_absent(key, 'plain', pwd, options)
    end

    plain_pwd = get_password(key, 'plain', options)
    if options['random'] && plain_pwd.nil?
      candidate = Trocla::Util.random_str(options['length'].to_i, options['charset'])
      plain_pwd = set_password_if_absent(key, 'plain', candidate, options.reject { |k, _| k == 'render' })
    elsif !options['random'] && plain_pwd.nil?
      raise "Password must be present as plaintext if you don't want a random password"
    end
    pwd = self.formats(format).format(plain_pwd, options)
    set_password_if_absent(key, format, pwd, options)
  end

  def get_password(key, format, options = {})
    render(format, decrypt(store.get(key, format)), options)
  end

  def reset_password(key, format, options = {})
    delete_password(key, format)
    password(key, format, options)
  end

  def delete_password(key, format = nil, options = {})
    v = store.delete(key, format)
    hooks_runner.run('delete', key, format, options)
    if v.is_a?(Hash)
      Hash[*v.map do |f, encrypted_value|
        [f, render(format, decrypt(encrypted_value), options)]
      end.flatten]
    else
      render(format, decrypt(v), options)
    end
  end

  def set_password(key, format, password, options = {})
    store.set(key, format, encrypt(password), options)
    hooks_runner.run('set', key, format, options)
    render(format, password, options)
  end

  def available_format(key, options = {})
    render(false, store.formats(key), options)
  end

  def search_key(key, options = {})
    render(false, store.search(key), options)
  end

  def synchronize_store(&block)
    store.synchronize(&block)
  end

  def formats(format)
    @format_cache[format] || @format_mutex.synchronize do
      @format_cache[format] ||= Trocla::Formats[format].new(self)
    end
  end

  def encryption
    @encryption || @init_mutex.synchronize do
      @encryption ||= Trocla::Encryptions[config['encryption']].new(config['encryption_options'], self)
    end
  end

  def config
    @config || @init_mutex.synchronize do
      @config ||= read_config
    end
  end

  def close
    store.close
  end

  private

  def set_password_if_absent(key, format, password, options = {})
    stored, inserted = store.set_if_absent(key, format, encrypt(password), options)
    if inserted
      hooks_runner.run('set', key, format, options)
      render(format, password, options)
    else
      render(format, decrypt(stored), options)
    end
  end

  def store
    @store || @init_mutex.synchronize do
      @store ||= build_store
    end
  end

  def build_store
    s = config['store']
    clazz = if s.is_a?(Symbol)
              Trocla::Stores[s]
            else
              require config['store_require'] if config['store_require']
              eval(s)
            end
    clazz.new(config['store_options'], self)
  end

  def hooks_runner
    @hooks_runner || @init_mutex.synchronize do
      @hooks_runner ||= Trocla::Hooks::Runner.new(self)
    end
  end

  def read_config
    if @config_file.nil?
      default_config
    else
      raise "Configfile #{@config_file} does not exist!" unless File.exist?(@config_file)

      c = default_config.merge(self.class.load_yaml(File.read(@config_file)))
      c['profiles'] = default_config['profiles'].merge(c['profiles'])
      # migrate all options to new store options
      # TODO: remove workaround in 0.3.0
      c['store_options']['adapter'] = c['adapter'] if c['adapter']
      c['store_options']['adapter_options'] = c['adapter_options'] if c['adapter_options']
      c['encryption_options'] = c['ssl_options'] if c['ssl_options']
      c
    end
  end

  def encrypt(value)
    encryption.encrypt(value)
  end

  def decrypt(value)
    return nil if value.nil?

    encryption.decrypt(value)
  end

  def render(format, output, options = {})
    if format && output && f = self.formats(format)
      f.render(output, options['render'] || {})
    else
      output
    end
  end

  def default_config
    Marshal.load(Marshal.dump(self.class.default_config_template))
  end

  def merge_profiles(profiles)
    Array(profiles).inject({}) do |res, profile|
      raise "No such profile #{profile} defined" unless profile_hash = config['profiles'][profile]

      profile_hash.merge(res)
    end
  end
end
