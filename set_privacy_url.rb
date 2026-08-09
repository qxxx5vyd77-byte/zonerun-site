# Sets ZoneRun's privacyPolicyUrl once the Pages site is live.
# Run: GEM_HOME=$HOME/.local/share/fastlane/4.0.0 \
#      GEM_PATH=$GEM_HOME:/opt/homebrew/Cellar/fastlane/2.232.1/libexec \
#      /opt/homebrew/opt/ruby/bin/ruby set_privacy_url.rb
# Refuses to set the field unless the URL actually returns 200 — a dead
# privacy link is worse than an empty field (App Review checks it).
require 'jwt'; require 'net/http'; require 'json'; require 'openssl'; require 'uri'

URL = 'https://qxxx5vyd77-byte.github.io/zonerun-site/privacy.html'
LOC_ID = '458271a6-7fa0-4179-b181-1da99e6e4dc3' # ZoneRun en-US appInfoLocalization
KEY = OpenSSL::PKey.read(File.read(File.expand_path('~/.private_keys/AuthKey_FS2759JKT4.p8')))

def token
  now = Time.now.to_i
  JWT.encode({ iss: '642be089-3334-4217-8bbc-06c3517003dd', iat: now, exp: now + 900,
               aud: 'appstoreconnect-v1' }, KEY, 'ES256', kid: 'FS2759JKT4')
end

def asc(method, path, body = nil)
  uri = URI("https://api.appstoreconnect.apple.com#{path}")
  http = Net::HTTP.new(uri.host, uri.port); http.use_ssl = true
  r = method == :get ? Net::HTTP::Get.new(uri) : Net::HTTP::Patch.new(uri)
  r['Authorization'] = "Bearer #{token}"; r['Content-Type'] = 'application/json'
  r.body = body.to_json if body
  resp = http.request(r)
  [resp.code.to_i, resp.body.to_s.empty? ? {} : JSON.parse(resp.body)]
end

# 1. Prove the page is actually live before pointing Apple at it.
uri = URI(URL)
resp = Net::HTTP.get_response(uri)
resp = Net::HTTP.get_response(URI(resp['location'])) if resp.is_a?(Net::HTTPRedirection)
abort "privacy page not live yet (HTTP #{resp.code}) — publish the repo first" unless resp.code.to_i == 200
abort 'page is live but does not look like the policy' unless resp.body.include?('Privacy Policy')
puts "page live: #{URL}"

# 2. Set it, then read it back.
code, d = asc(:patch, "/v1/appInfoLocalizations/#{LOC_ID}",
              { data: { type: 'appInfoLocalizations', id: LOC_ID,
                        attributes: { privacyPolicyUrl: URL } } })
abort "PATCH failed #{code}: #{(d['errors'] || []).map { |e| e['detail'] }.join('; ')}" unless code == 200

code, d = asc(:get, "/v1/appInfoLocalizations/#{LOC_ID}")
puts "privacyPolicyUrl now = #{d.dig('data', 'attributes', 'privacyPolicyUrl').inspect}"
