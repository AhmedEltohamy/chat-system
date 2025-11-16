config = YAML.load(ERB.new(File.read("#{Rails.root}/config/elasticsearch.yml")).result)[Rails.env].symbolize_keys

Elasticsearch::Model.client = Elasticsearch::Client.new(
  hosts: ["#{config[:host]}:#{config[:port]}"]
)