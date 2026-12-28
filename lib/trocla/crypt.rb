# frozen_string_literal: true

require 'digest/md5'
require 'digest/sha2'

class Trocla
  # Thread-safe MD5-crypt ($1$), SHA256-crypt ($5$), and SHA512-crypt ($6$).
  #
  # Why Trocla ships this implementation:
  # - Ruby 4.1+ removed `String#crypt` from core.
  # - On JRuby (e.g. OpenVox / Puppet Server), `String#crypt` calls libc's
  #   non-reentrant `crypt(3)` via jnr-posix rather than `crypt_r(3)`, corrupting
  #   its shared static buffer when multiple threads hash concurrently.
  # - Some OS `crypt(3)` implementations disable `$1$`, `$5$`, or `$6$`.
  #
  # Why external gems are not used instead:
  # - `string-crypt` is a native C extension (no JRuby support, and requires Ruby >= 4.1).
  # - `unix-crypt` is unmaintained (and fails on frozen UTF-8 strings / lacks salt validation).
  #
  # Native `String#crypt` is still used on MRI <= 4.0 (where `crypt_r(3)` is thread-safe);
  # pure-Ruby stdlib `Digest` is used everywhere else.
  module Crypt
    CRYPT64 = './0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
    SALT_PATTERN = /\A[.\/0-9A-Za-z]*\z/
    MAX_PASSWORD_BYTES = 511
    USE_NATIVE_CRYPT = (RUBY_ENGINE == 'ruby' && String.method_defined?(:crypt))

    MD5_GROUPS = [
      [0, 6, 12, 4], [1, 7, 13, 4], [2, 8, 14, 4], [3, 9, 15, 4],
      [4, 10, 5, 4], [nil, nil, 11, 2]
    ].freeze

    SHA256_GROUPS = [
      [0, 10, 20, 4], [21, 1, 11, 4], [12, 22, 2, 4], [3, 13, 23, 4],
      [24, 4, 14, 4], [15, 25, 5, 4], [6, 16, 26, 4], [27, 7, 17, 4],
      [18, 28, 8, 4], [9, 19, 29, 4], [nil, 31, 30, 3]
    ].freeze

    SHA512_GROUPS = [
      [0, 21, 42, 4], [22, 43, 1, 4], [44, 2, 23, 4], [3, 24, 45, 4],
      [25, 46, 4, 4], [47, 5, 26, 4], [6, 27, 48, 4], [28, 49, 7, 4],
      [50, 8, 29, 4], [9, 30, 51, 4], [31, 52, 10, 4], [53, 11, 32, 4],
      [12, 33, 54, 4], [34, 55, 13, 4], [56, 14, 35, 4], [15, 36, 57, 4],
      [37, 58, 16, 4], [59, 17, 38, 4], [18, 39, 60, 4], [40, 61, 19, 4],
      [62, 20, 41, 4], [nil, nil, 63, 2]
    ].freeze

    module_function

    def md5(password, salt)
      pw, s = prepare_inputs!(password, salt, 8)
      native_crypt(pw, "$1$#{s}$") || compute_md5(pw, s)
    end

    def sha256(password, salt, rounds: nil)
      pw, s = prepare_inputs!(password, salt, 16)
      r, prefix = sha2_prefix('5', s, rounds)
      native_crypt(pw, prefix) || compute_sha2(Digest::SHA256, prefix, SHA256_GROUPS, pw, s, r)
    end

    def sha512(password, salt, rounds: nil)
      pw, s = prepare_inputs!(password, salt, 16)
      r, prefix = sha2_prefix('6', s, rounds)
      native_crypt(pw, prefix) || compute_sha2(Digest::SHA512, prefix, SHA512_GROUPS, pw, s, r)
    end

    def pure_md5(password, salt)
      pw, s = prepare_inputs!(password, salt, 8)
      compute_md5(pw, s)
    end

    def pure_sha256(password, salt, rounds: nil)
      pw, s = prepare_inputs!(password, salt, 16)
      r, prefix = sha2_prefix('5', s, rounds)
      compute_sha2(Digest::SHA256, prefix, SHA256_GROUPS, pw, s, r)
    end

    def pure_sha512(password, salt, rounds: nil)
      pw, s = prepare_inputs!(password, salt, 16)
      r, prefix = sha2_prefix('6', s, rounds)
      compute_sha2(Digest::SHA512, prefix, SHA512_GROUPS, pw, s, r)
    end

    def prepare_inputs!(password, salt, max_salt_len)
      raise ArgumentError, 'password cannot be nil' if password.nil?
      unless password.encoding.ascii_compatible?
        raise Encoding::CompatibilityError, "incompatible password encoding: #{password.encoding}"
      end

      pw = password.b
      raise ArgumentError, 'password contains null byte' if pw.include?("\x00".b)
      if pw.bytesize > MAX_PASSWORD_BYTES
        raise Errno::ERANGE, "password exceeds maximum crypt length (#{MAX_PASSWORD_BYTES} bytes)"
      end

      s_raw = salt.to_s
      unless s_raw.encoding.ascii_compatible?
        raise Encoding::CompatibilityError, "incompatible salt encoding: #{s_raw.encoding}"
      end
      unless s_raw.ascii_only? && SALT_PATTERN.match?(s_raw)
        raise ArgumentError, 'invalid salt characters (allowed: [./0-9A-Za-z])'
      end

      [pw, s_raw[0, max_salt_len]]
    end

    def sha2_prefix(magic_id, s, rounds)
      if rounds.nil?
        [5000, "$#{magic_id}$#{s}$"]
      else
        r = Integer(rounds).clamp(1000, 999_999_999)
        [r, "$#{magic_id}$rounds=#{r}$#{s}$"]
      end
    end

    def native_crypt(pw, prefix)
      return nil unless USE_NATIVE_CRYPT

      res = pw.crypt(prefix)
      res && res.start_with?(prefix) ? res.encode(Encoding::UTF_8) : nil
    rescue Errno::EINVAL, Errno::ENOSYS, Errno::EOPNOTSUPP
      nil
    end

    def compute_md5(pw, s_ascii)
      s = s_ascii.b
      magic = '$1$'.b

      d = Digest::MD5.new
      d << pw << s << pw
      alt = d.digest!

      d << pw << magic << s << repeat_bytes(alt, pw.bytesize)

      n = pw.bytesize
      while n > 0
        d << ((n & 1) != 0 ? "\x00".b : pw.byteslice(0, 1))
        n >>= 1
      end
      final = d.digest!

      1000.times do |i|
        d << ((i & 1) != 0 ? pw : final)
        d << s unless (i % 3).zero?
        d << pw unless (i % 7).zero?
        d << ((i & 1) != 0 ? final : pw)
        final = d.digest!
      end

      "$1$#{s_ascii}$#{encode64(final, MD5_GROUPS)}".encode(Encoding::UTF_8)
    end

    def compute_sha2(digest_class, prefix, groups, pw, s_ascii, rounds)
      s = s_ascii.b

      d = digest_class.new
      d << pw << s << pw
      alt = d.digest!

      d << pw << s << repeat_bytes(alt, pw.bytesize)

      n = pw.bytesize
      while n > 0
        d << ((n & 1) != 0 ? alt : pw)
        n >>= 1
      end
      ac = d.digest!

      pw.bytesize.times { d << pw }
      p_bytes = repeat_bytes(d.digest!, pw.bytesize)

      (16 + ac.getbyte(0)).times { d << s }
      s_bytes = repeat_bytes(d.digest!, s.bytesize)

      rounds.times do |i|
        d << ((i & 1) != 0 ? p_bytes : ac)
        d << s_bytes unless (i % 3).zero?
        d << p_bytes unless (i % 7).zero?
        d << ((i & 1) != 0 ? ac : p_bytes)
        ac = d.digest!
      end

      "#{prefix}#{encode64(ac, groups)}".encode(Encoding::UTF_8)
    end

    def repeat_bytes(src, len)
      return ''.b if len <= 0

      full, rem = len.divmod(src.bytesize)
      out = src * full
      out << src.byteslice(0, rem) if rem > 0
      out
    end

    def encode64(bytes, groups)
      out = +''
      groups.each do |a, b, c, n|
        v = (a ? bytes.getbyte(a) << 16 : 0) |
            (b ? bytes.getbyte(b) << 8  : 0) |
            (c ? bytes.getbyte(c)       : 0)
        n.times do
          out << CRYPT64.getbyte(v & 0x3f)
          v >>= 6
        end
      end
      out
    end
  end
end
