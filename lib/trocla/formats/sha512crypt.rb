# salted crypt
class Trocla::Formats::Sha512crypt < Trocla::Formats::Base
  def format(plain_password, options = {})
    Trocla::Crypt.sha512(
      plain_password,
      options['salt'] || Trocla::Util.salt(16),
      rounds: options['rounds']
    )
  end
end
