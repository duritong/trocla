# a simple in memory store just as an example
class Trocla::Stores::Memory < Trocla::Store
  attr_reader :memory

  def initialize(config, trocla)
    super(config, trocla)
    @memory = {}
  end

  def get(key, format)
    @monitor.synchronize do
      if !expired?(key)
        (h = memory[key]) ? h[format] : nil
      else
        delete_all(key)
        nil
      end
    end
  end

  def formats(key)
    @monitor.synchronize do
      if expired?(key)
        delete_all(key)
        return nil
      end
      h = memory[key]
      (h.nil? || h.empty?) ? nil : h.keys
    end
  end

  def search(key)
    @monitor.synchronize do
      r = memory.keys.grep(/#{key}/)
      r.empty? ? nil : r
    end
  end

  private

  def set_plain(key, value, options)
    memory[key] = { 'plain' => value }
    set_expires(key, options['expires'])
  end

  def set_format(key, format, value, options)
    memory[key] = (memory[key] || {}).merge({ format => value })
    set_expires(key, options['expires'])
  end

  def delete_all(key)
    memory.delete(key)
  end

  def delete_format(key, format)
    return nil unless (h = memory[key])

    old_val = h.delete(format)
    if h.reject { |k, _| k == '_expires' || k == '_expires_at' }.empty?
      memory.delete(key)
    else
      set_expires(key, nil)
    end
    old_val
  end

  def set_expires(key, expires)
    return unless (h = memory[key])

    expires = h['_expires'] if expires.nil?
    if expires && expires > 0
      h['_expires'] = expires
      h['_expires_at'] = Time.now + expires
    else
      h.delete('_expires')
      h.delete('_expires_at')
    end
  end

  def expired?(key)
    (h = memory[key]) &&
      (a = h['_expires_at']).is_a?(Time) &&
      (a < Time.now)
  end
end
