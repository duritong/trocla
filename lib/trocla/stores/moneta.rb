# the default moneta based store
class Trocla::Stores::Moneta < Trocla::Store
  MONITORS_MUTEX = Mutex.new
  @monitors = {}

  class << self
    def monitor_for(path)
      MONITORS_MUTEX.synchronize do
        @monitors[path] ||= Monitor.new
      end
    end
  end

  attr_reader :moneta

  def initialize(config, trocla)
    super(config, trocla)
    require 'moneta'
    raw_opts = store_config['adapter_options'] || {}
    # load expire support by default
    adapter_options = {
      :expires => true
    }.merge(raw_opts)
    @moneta = Moneta.new(store_config['adapter'], adapter_options)

    curr = @moneta
    curr = curr.adapter while curr.respond_to?(:adapter)
    @pstore_adapter = curr if defined?(::Moneta::Adapters::PStore) && curr.is_a?(::Moneta::Adapters::PStore)

    # Ruby 3.1+ YAML::Store#load only permits Symbol, while Moneta::Expires stores Rational timestamps.
    if @pstore_adapter && defined?(::YAML::Store) && @pstore_adapter.backend.is_a?(::YAML::Store) && YAML.respond_to?(:safe_load)
      def (@pstore_adapter.backend).load(content)
        YAML.safe_load(content, permitted_classes: [Symbol, Rational, Date, Time], aliases: true) || {}
      end
    end

    file_path = raw_opts[:file] || raw_opts['file'] || raw_opts[:dir] || raw_opts['dir']
    if file_path
      expanded = File.expand_path(file_path)
      @monitor = self.class.monitor_for(expanded)
      @lock_file_path = "#{expanded}.lock" unless @pstore_adapter
    else
      @lock_file_path = nil
    end
  end

  def synchronize(&block)
    @monitor.synchronize do
      if @pstore_adapter
        @pstore_adapter.send(:transaction, false, &block)
      elsif @lock_file_path
        with_file_lock(&block)
      else
        yield
      end
    end
  end

  def close
    @monitor.synchronize { moneta.close }
  end

  def get(key, format)
    @monitor.synchronize { moneta.fetch(key, {})[format] }
  end

  def formats(key)
    @monitor.synchronize do
      r = moneta.fetch(key)
      r.nil? ? nil : r.keys
    end
  end

  def search(key)
    raise 'The search option is not available for any adapter other than Sequel or YAML' unless store_config['adapter'] == :Sequel || store_config['adapter'] == :YAML

    @monitor.synchronize do
      r = search_keys(key)
      r.empty? ? nil : r
    end
  end

  private

  def with_file_lock
    lock_key = :"trocla_flock_#{@lock_file_path}"
    return yield if Thread.current[lock_key]

    File.open(@lock_file_path, File::RDWR | File::CREAT, 0o600) do |f|
      f.flock(File::LOCK_EX)
      Thread.current[lock_key] = true
      yield
    ensure
      Thread.current[lock_key] = nil
    end
  end

  def set_plain(key, value, options)
    h = { 'plain' => value }
    mo = moneta_options(key, options)
    if options['expires'] && options['expires'] > 0
      h['_expires'] = options['expires']
    else
      # be sure that we disable the existing
      # expires if nothing is set.
      mo[:expires] = false
    end
    moneta.store(key, h, mo)
  end

  def set_format(key, format, value, options)
    moneta.store(
      key,
      moneta.fetch(key, {}).merge({ format => value }),
      moneta_options(key, options)
    )
  end

  def delete_all(key)
    moneta.delete(key)
  end

  def delete_format(key, format)
    old_val = (h = moneta.fetch(key, {})).delete(format)
    h.empty? ? moneta.delete(key) : moneta.store(key, h, moneta_options(key, {}))
    old_val
  end

  def moneta_options(key, options)
    res = {}
    if options.key?('expires')
      res[:expires] = options['expires']
    elsif e = moneta.fetch(key, {})['_expires']
      res[:expires] = e
    end
    res
  end

  def search_keys(key)
    if store_config['adapter'] == :YAML && @pstore_adapter
      keys = @pstore_adapter.send(:transaction, true) { @pstore_adapter.backend.roots }
    else
      _moneta = Moneta.new(store_config['adapter'], (store_config['adapter_options'] || {}).merge({ :expires => false }))
      if store_config['adapter'] == :Sequel
        keys = _moneta.adapter.backend[:trocla].select_order_map { from_base64(:k) }
      elsif store_config['adapter'] == :YAML
        keys = _moneta.adapter.backend.transaction(true) { _moneta.adapter.backend.roots }
      end
      _moneta.close
    end
    regexp = Regexp.new("#{key}")
    keys.select { |k| regexp.match(k) }
  end
end
