# salted crypt
class Trocla::Formats::Sha256crypt < Trocla::Formats::Base
  def format(plain_password, options = {})
    Trocla::Crypt.sha256(
      plain_password,
      options['salt'] || Trocla::Util.salt(16),
      rounds: options['rounds']
    )
  end
end
