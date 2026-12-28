# salted crypt
class Trocla::Formats::Md5crypt < Trocla::Formats::Base
  def format(plain_password, options = {})
    Trocla::Crypt.md5(plain_password, options['salt'] || Trocla::Util.salt(8))
  end
end
