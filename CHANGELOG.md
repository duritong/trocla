# Changelog

## to 0.12.0

* Guard store reads and writes across concurrent threads and processes with atomic insert-if-absent password creation
* Make X.509 CA serial reservation atomic and support Rational expiry timestamps on Ruby 3.1+ YAML::Store
* Add `Trocla::Crypt` with thread-safe pure-Ruby MD5/SHA256/SHA512 crypt support: Ruby 4.1+ removed `String#crypt`, and JRuby's `String#crypt` uses non-thread-safe libc `crypt(3)` (`string-crypt` is a native C extension without JRuby/Ruby <= 4.0 support, and `unix-crypt` is unmaintained)
* Collapse multi-step PStore mutations into single transactions and memoize format list and default config

## to 0.11.0

* Drop support for EOL Ruby versions (< 3.1)
* Add automated release workflow via GitHub Actions using Trusted Publishing
* Setup Dependabot for bundler and github-actions
* Fix test suite on Ruby 3.2 and modern JRuby

## to 0.10.0

* Switch to use Argon2id gem instead of argon2, since the former has better JRuby support

## to 0.9.0

* Remove yescrypt - since supporting it on JRuby is a mess

## to 0.8.0

* Add Argon2 format - Fixes [#84](https://github.com/duritong/trocla/issues/84)
* Add yescrypt format - Fixes [#81](https://github.com/duritong/trocla/issues/81) - not supported on Jruby

## to 0.7.0

* bump support for various dependencies and ruby versions
* get rid off jeweler gem

## to 0.6.0

* move away from sha1 since they are not supported anymore on all distributions
* fix tests on various platforms and newer ruby versions
* introduce hooks for set and delete actions

## to 0.5.1

* support more moneta versions (#78) - Thank you [jcharaoui](https://github.com/jcharaoui)
* Fix issue with passing down expires to vault (#79) - Thank you [Steffy Fort](https://github.com/fe80)
* Don't require openssl Gem and make sure we don't regress on JRuby

## to 0.5.0

* moved from travis ci to github actions (#73) - Thank you [Georg-g](https://github.com/geor-g)
* Support expire in vault (#71) - Thank you [Steffy Fort](https://github.com/fe80)
* Syntax improvements (#70) - Thank you [Steffy Fort](https://github.com/fe80)
* Add SCRAM-SHA-256 postgres support (#69) - Thank you [Steffy Fort](https://github.com/fe80)
* Support destroying and entry to properly clean up in vault (#68) - Thank you [Steffy Fort](https://github.com/fe80)
* Support search with vault backend (#67) - Thank you [Steffy Fort](https://github.com/fe80)
* Add wireguard format (#65) - Thank you [Jonas Genannt](https://github.com/hggh)
* Expand search path for sample config - Thank you [Anarcat](https://github.com/anarcat)

## to 0.4.0

* Add vault backend (#61) - Thank you [Steffy Fort](https://github.com/fe80)
* Add sshkey format similar to the OpenSSL - Thank you [Raphaël Rondeau](https://github.com/rrondeau)
* format/x509 allow to render 'publickeyonly' (#62) - Thank you [Thomas Weißschuh](https://github.com/t-8ch)
* Add a method to search for keys and list all formats of a key (#49) - Thank you - [Steffy Fort](https://github.com/fe80)
* Proper return code on cli (#57) - Thank you [Steffy Fort](https://github.com/fe80)
* expand search path for sample config file to fix autopkgtest (#64) - Thank you  [anarcat](https://github.com/anarcat)
* drop support for ruby < 2.7 & update dependencies
* skip self-signed cert verification test on newer openssl version (#63)
* Fix reseting passwords when using SSL encryption (#52)

## to 0.3.0

* Add open method to be able to immediately close a trocla store after using it - thanks martinpfeiffer
* Add typesafe charset - thanks hggh
* Support cost option for bcrypt
* address concurrency corner cases, when 2 concurrent threads or even processes
  are currently calculating the same (expensive) format.
* parse additional options on cli (#39 & #46) - thanks fe80

## to 0.2.3

1. Add extended CA validity profiles
1. Make it possible to define keyUsage

## to 0.2.2

1. Bugfix to render output correctly also on an already existing set
1. Fix tests not working around midnight, due to timezone differences

## to 0.2.1

1. New Feature: Introduce a way to render specific formats, mainly this allows you to control the output of a specific format. See the x509 format for more information.

## to 0.2.0

1. New feature profiles: Introduce profiles to make it easy to have a default set of properties. See the profiles section for more information.
1. New feature expiration: Make it possible that keys can have an expiration. See the expiration section for more information.
1. Increase default password length to 16.
1. Add a console safe password charset. It should provide a subset of chars that are easier to type on a physical keyboard.
1. Fix a bug with encryptions while deleting all formats.
1. Introduce pluggable stores, so in the future we are able to talk to different backends and not only moneta. For testing and inspiration a simple in memory storage backend was added.
1. CHANGE: moneta's configuration for `adapter` & `adapter_options` now live under store_options in the configuration file. Till 0.3.0 old configuration entries will still be accepted.
1. CHANGE: ssl_options is now known as encryption_options. Till 0.3.0 old configuration entries will still be accepted.
1. Improve randomness when creating a serial number.
1. Add a new charset: hexadecimal
1. Add support for name constraints within the x509 format
1. Clarify documentation of the set action, as well as introduce `--no-format` for the set action.

## to 0.1.3

1. CHANGE: Self signed certificates are no longer CAs by default, actually they have never been due to a bug. If you want that a certificate is also a CA, you *must* pass `become_ca: true` to the options hash. But this makes it actually possible, that you can even have certificate chains. Thanks for initial hint to [Adrien Bréfort](https://github.com/abrefort)
1. Default keysize is now 4096
1. SECURITY: Do not increment serial, rather choose a random one.
1. Fixing setting of altnames, was not possible due to bug, till now.
1. Add extended tests for the x509 format, that describe all the internal specialities and should give an idea how it can be used.
1. Add cli option to list all formats

## to 0.1.1

1. fix storing data longer that public Keysize -11. Thanks [Timo Goebel](https://github.com/timogoebel)
1. add a numeric only charset. Thanks [Jonas Genannt](https://github.com/hggh)
1. fix reading key expire time. Thanks [asquelt](https://github.com/asquelt)

## to 0.1.0

1. Supporting encryption of the backends. Many thanks to Thomas Gelf
1. Adding a windows safe password charset

## to 0.0.12

1. change from sha1 signature for the x509 format to sha2
1. Fix an issue where shellsafe characters might have already been initialized with shell-unsafe characters. Plz review any shell-safe character passwords regarding this problem. See the [fix](https://github.com/duritong/trocla/pull/19) for more information. Thanks [asquelt](https://github.com/asquelt) for the fix.

## to 0.0.8

1. be sure to update as well the moneta gem, trocla now uses the official moneta releases and supports current avaiable versions.
1. Options for moneta's backends have changed. For example, if you are using the yaml-backend you will likely need to change the adapter option `:path:` to `:file:` to match moneta's new API.
1. **IMPORTANT:** If you are using the yaml backend you need to migrate the current data *before* using the new trocla version! You can migrate the datastore by using the following two sed commands: `sed -i 's/^\s\{3\}/ /' /PATH/TO/trocla_data.yaml` && `sed -i '/^\s\{2\}value\:/d' /PATH/TO/trocla_data.yaml`.
1. **SECURITY:** Previous versions of trocla used quite a simple random generator. Especially in combination with the puppet `fqdn_rand` function, you likely have very predictable random passwords and I recommend you to regenerate all randomly generated passwords! Now!
