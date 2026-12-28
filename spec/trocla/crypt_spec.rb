# frozen_string_literal: true

require File.expand_path('../spec_helper', __dir__)

describe Trocla::Crypt do
  describe 'official Poul-Henning Kamp MD5-crypt ($1$) test vectors' do
    it 'matches standard and UTF-8/binary MD5-crypt vectors' do
      expect(Trocla::Crypt.pure_md5('Hello world!', 'saltstri')).to eq(
        '$1$saltstri$YMyguxXMBpd2TEZ.vS/3q1'
      )
      expect(Trocla::Crypt.pure_md5('', '12345678')).to eq(
        '$1$12345678$xek.CpjQUVgdf/P2N9KQf/'
      )
      expect(Trocla::Crypt.pure_md5('Hello world!', 'saltstringsalt')).to eq(
        '$1$saltstri$YMyguxXMBpd2TEZ.vS/3q1'
      )
      expect(Trocla::Crypt.md5('Hello world!', 'saltstri').encoding).to eq(Encoding::UTF_8)
    end
  end

  describe 'official Ulrich Drepper SHA256-crypt ($5$) and SHA512-crypt ($6$) vectors (all 14)' do
    it 'matches all 7 official SHA256-crypt vectors including explicit rounds and clamping' do
      expect(Trocla::Crypt.pure_sha256('Hello world!', 'saltstring')).to eq(
        '$5$saltstring$5B8vYYiY.CVt1RlTTf8KbXBH3hsxY/GNooZaBBGWEc5'
      )
      expect(Trocla::Crypt.pure_sha256('Hello world!', 'saltstringsaltstring', rounds: 10_000)).to eq(
        '$5$rounds=10000$saltstringsaltst$3xv.VbSHBb41AL9AvLeujZkZRBAwqFMz2.opqey6IcA'
      )
      expect(Trocla::Crypt.pure_sha256('This is just a test', 'toolongsaltstring', rounds: 5000)).to eq(
        '$5$rounds=5000$toolongsaltstrin$Un/5jzAHMgOGZ5.mWJpuVolil07guHPvOW8mGRcvxa5'
      )
      expect(Trocla::Crypt.pure_sha256(
        'a very much longer text to encrypt.  This one even stretches over morethan one line.',
        'toolongsaltstring',
        rounds: 1400
      )).to eq(
        '$5$rounds=1400$toolongsaltstrin$05nbLiUtunRTlCtbElJmAcRSCWKdOyr1SiUYmFgKH19'
      )
      expect(Trocla::Crypt.pure_sha256(
        'we have a short salt string but not a short password',
        'short',
        rounds: 77_777
      )).to eq(
        '$5$rounds=77777$short$JiO1O3ZpDAxGJeaDIuqCoEFysAe1mZNJRs3pw0KQRd/'
      )
      expect(Trocla::Crypt.pure_sha256('a short string', 'asaltof16chars..', rounds: 123_456)).to eq(
        '$5$rounds=123456$asaltof16chars..$gP3VQ/6X7UUEW3HkBn2w1/Ptq2jxPyzV/cZKmF/wJvD'
      )
      expect(Trocla::Crypt.pure_sha256('the minimum number is still observed', 'roundstoolow', rounds: 10)).to eq(
        '$5$rounds=1000$roundstoolow$yfvwcWrQ8l/K0DAWyuPMDNHpIVlTQebY9l/gL972bIC'
      )
    end

    it 'matches all 7 official SHA512-crypt vectors including explicit rounds and clamping' do
      expect(Trocla::Crypt.pure_sha512('Hello world!', 'saltstring')).to eq(
        '$6$saltstring$svn8UoSVapNtMuq1ukKS4tPQd8iKwSMHWjl/O817G3uBnIFNjnQJuesI68u4OTLiBFdcbYEdFCoEOfaS35inz1'
      )
      expect(Trocla::Crypt.pure_sha512('Hello world!', 'saltstringsaltstring', rounds: 10_000)).to eq(
        '$6$rounds=10000$saltstringsaltst$OW1/O6BYHV6BcXZu8QVeXbDWra3Oeqh0sbHbbMCVNSnCM/UrjmM0Dp8vOuZeHBy/YTBmSK6H9qs/y3RnOaw5v.'
      )
      expect(Trocla::Crypt.pure_sha512('This is just a test', 'toolongsaltstring', rounds: 5000)).to eq(
        '$6$rounds=5000$toolongsaltstrin$lQ8jolhgVRVhY4b5pZKaysCLi0QBxGoNeKQzQ3glMhwllF7oGDZxUhx1yxdYcz/e1JSbq3y6JMxxl8audkUEm0'
      )
      expect(Trocla::Crypt.pure_sha512(
        'a very much longer text to encrypt.  This one even stretches over morethan one line.',
        'toolongsaltstring',
        rounds: 1400
      )).to eq(
        '$6$rounds=1400$toolongsaltstrin$quq7//qq8NFIjTjoMTePSRngjvTpR6os5df7inW1LaymwQfUM3D6K8RgKURGEdlnIyvOg5IZMMsPcfm5q2.A41'
      )
      expect(Trocla::Crypt.pure_sha512(
        'we have a short salt string but not a short password',
        'short',
        rounds: 77_777
      )).to eq(
        '$6$rounds=77777$short$WuQyW2YR.hBNpjjRhpYD/ifIw05xdfeEyQoMxIXbkvr0gge1a1x3yRULJ5CCaUeOxFmtlcGZelFl5CxtgfiAc0'
      )
      expect(Trocla::Crypt.pure_sha512('a short string', 'asaltof16chars..', rounds: 123_456)).to eq(
        '$6$rounds=123456$asaltof16chars..$BtCwjqMJGx5hrJhZywWvt0RLE8uZ4oPwcelCjmw2kSYu.Ec6ycULevoBK25fs2xXgMNrCzIMVcgEJAstJeonj1'
      )
      expect(Trocla::Crypt.pure_sha512('the minimum number is still observed', 'roundstoolow', rounds: 10)).to eq(
        '$6$rounds=1000$roundstoolow$kUMsbe306n21p9R.FRkW3IGn.S9NPN0x50YhH1xhLsPuWGsUSklZt58jaTfF4ZEQpyUNGc0dqbpBYYBaHHrsX.'
      )
    end
  end

  describe 'input validation, encoding normalization, and thread safety' do
    it 'always returns UTF-8 strings from both native and pure paths' do
      expect(Trocla::Crypt.sha256('utf8-äöü-🔑', 'qaK5P0fE').encoding).to eq(Encoding::UTF_8)
      expect(Trocla::Crypt.pure_sha256('utf8-äöü-🔑', 'qaK5P0fE').encoding).to eq(Encoding::UTF_8)
      expect(Trocla::Crypt.sha256('utf8-äöü-🔑', 'qaK5P0fE')).to eq(
        Trocla::Crypt.pure_sha256('utf8-äöü-🔑', 'qaK5P0fE')
      )
    end

    it 'rejects NUL bytes, non-ASCII-compatible encodings, overlong passwords, and illegal salt characters' do
      expect { Trocla::Crypt.sha512("abc\x00def", '12345678') }.to raise_error(ArgumentError, /null byte/)
      expect { Trocla::Crypt.sha512('secret'.encode('UTF-16LE'), '12345678') }.to raise_error(Encoding::CompatibilityError)
      expect { Trocla::Crypt.sha512('a' * 512, '12345678') }.to raise_error(Errno::ERANGE)
      expect { Trocla::Crypt.sha512('secret', 'ab$cd') }.to raise_error(ArgumentError, /invalid salt/)
      expect { Trocla::Crypt.sha512('secret', "ab:cd\n") }.to raise_error(ArgumentError, /invalid salt/)
      expect { Trocla::Crypt.sha512('secret', 'tütütütü') }.to raise_error(ArgumentError, /invalid salt/)
    end

    it 'produces identical hashes across concurrent threads on pure_sha512 and sha512' do
      expected = Trocla::Crypt.pure_sha512('concurrent-secret', 'qaK5P0fE')
      results = 8.times.map do |i|
        Thread.new do
          3.times.map do
            i.even? ? Trocla::Crypt.pure_sha512('concurrent-secret', 'qaK5P0fE') : Trocla::Crypt.sha512('concurrent-secret', 'qaK5P0fE')
          end
        end
      end.flat_map(&:value)

      expect(results.uniq).to eq([expected])
    end
  end
end
