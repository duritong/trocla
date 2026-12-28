require 'securerandom'
class Trocla
  # Utils
  class Util
    NUMERIC           = ('0'..'9').to_a.freeze
    ALPHANUMERIC      = (('a'..'z').to_a + ('A'..'Z').to_a + NUMERIC).freeze
    SPECIAL_CHARS     = '*()&![]{}-'.chars.freeze
    SHELLSAFE_CHARS   = '+%/@=?_.,:'.chars.freeze
    WINDOWSSAFE_CHARS = '+%/@=?_.,'.chars.freeze
    CONSOLESAFE_CHARS = '+.-,_'.chars.freeze
    SHELLSAFE         = (ALPHANUMERIC + SHELLSAFE_CHARS).uniq.freeze

    CHARSETS = {
      'default'     => (SHELLSAFE + SPECIAL_CHARS).uniq.freeze,
      'alphanumeric'=> ALPHANUMERIC,
      'shellsafe'   => SHELLSAFE,
      'windowssafe' => (ALPHANUMERIC + WINDOWSSAFE_CHARS).uniq.freeze,
      'numeric'     => NUMERIC,
      'hexadecimal' => (NUMERIC + ('a'..'f').to_a).uniq.freeze,
      'consolesafe' => (ALPHANUMERIC + CONSOLESAFE_CHARS).uniq.freeze,
      'typesafe'    => (('a'..'x').to_a - ['i'] - ['l'] + ('A'..'X').to_a - ['I'] - ['L'] + ('1'..'9').to_a).uniq.freeze
    }.freeze

    class << self
      def random_str(length = 12, charset = 'default')
        char = charsets[charset] || charsets['default']
        charsets_size = char.size
        (1..length).collect { |_| char[rand_num(charsets_size)] }.join.to_s
      end

      def salt(length = 8)
        random_str(length, 'alphanumeric')
      end

      private

      def rand_num(n)
        SecureRandom.random_number(n)
      end

      def charsets
        CHARSETS
      end
    end
  end
end
