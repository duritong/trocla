require File.expand_path(File.dirname(__FILE__) + '/../../spec_helper')

require 'tmpdir'
require 'trocla/stores/moneta'

describe Trocla::Stores::Moneta do
  include_examples 'store_validation', Trocla::Stores::Moneta.new({'adapter' => :Memory},{:expires => true})

  context 'with YAML backend and concurrent access' do
    around(:each) do |example|
      Dir.mktmpdir('trocla-moneta-spec') do |dir|
        @yaml_file = File.join(dir, 'trocla_data.yaml')
        @cfg_file = File.join(dir, 'troclarc.yaml')
        File.write(@cfg_file, YAML.dump(
          'store' => :moneta,
          'store_options' => {
            'adapter' => :YAML,
            'adapter_options' => { :file => @yaml_file }
          }
        ))
        example.run
      end
    end

    it 'supports expiration with Rational timestamps on YAML::Store' do
      t = Trocla.new(@cfg_file)
      t.set_password('exp_yaml', 'plain', 'secret', 'expires' => 60)
      expect(Trocla.new(@cfg_file).get_password('exp_yaml', 'plain')).to eq('secret')
    end

    it 'converges on one secret and keeps plain consistent across threads' do
      shared = Trocla.new(@cfg_file)
      threads = 8.times.map do |i|
        Thread.new do
          inst = i.even? ? shared : Trocla.new(@cfg_file)
          [
            inst.password('shared_login', 'sha512crypt'),
            inst.password("per_thread_#{i}", 'plain')
          ]
        end
      end

      results = threads.map(&:value)
      hashes = results.map(&:first)
      expect(hashes.uniq.size).to eq(1)

      plain = shared.get_password('shared_login', 'plain')
      salt = hashes.first.split('$')[2]
      expect(Trocla::Crypt.sha512(plain, salt)).to eq(hashes.first)
      expect(results.map(&:last).uniq.size).to eq(8)
    end

    if Process.respond_to?(:fork) && RUBY_ENGINE != 'jruby'
      it 'converges on shared secrets and preserves all X509 CA serials across forked processes' do
        Trocla.new(@cfg_file).password('ca_test', 'x509', 'CN' => 'Test CA', 'become_ca' => true, 'keysize' => 1024)

        readers = 4.times.map do |p|
          r, w = IO.pipe
          pid = fork do
            r.close
            inst = Trocla.new(@cfg_file)
            shared_pw = inst.password('cross_proc_pw', 'sha512crypt')
            cert_pem = inst.password("leaf_#{p}", 'x509',
              'CN' => "leaf#{p}.example.com",
              'ca' => 'ca_test',
              'keysize' => 1024,
              'render' => { 'certonly' => true }
            )
            w.write(Marshal.dump([shared_pw, cert_pem]))
            w.close
            exit!(0)
          end
          w.close
          [pid, r]
        end

        results = readers.map do |pid, r|
          data = Marshal.load(r.read)
          r.close
          Process.wait(pid)
          data
        end

        expect(results.map(&:first).uniq.size).to eq(1)

        serials = YAML.safe_load(Trocla.new(@cfg_file).get_password('ca_test_all_serials', 'plain'))
        cert_serials = results.map { |_, pem| OpenSSL::X509::Certificate.new(pem).serial.to_i }
        expect(cert_serials.uniq.size).to eq(4)
        expect(serials).to include(*cert_serials)
      end
    end
  end
end
