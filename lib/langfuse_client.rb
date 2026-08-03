require "net/http"

class LangfuseClient
  PAGE_LIMIT = 1000

  def create_dataset(name:, description: nil)
    post("/api/public/v2/datasets", { name: name, description: description }.compact)
  end

  def create_dataset_item(id:, dataset_name:, input:, expected_output:, metadata: nil)
    post("/api/public/dataset-items", {
      id: id,
      datasetName: dataset_name,
      input: input,
      expectedOutput: expected_output,
      metadata: metadata
    }.compact)
  end

  def dataset_items(dataset_name)
    get("/api/public/dataset-items", datasetName: dataset_name).fetch("data")
  end

  def create_score(name:, value:, trace_id:, observation_id: nil, comment: nil)
    post("/api/public/scores", {
      name: name,
      value: value,
      comment: comment,
      traceId: trace_id,
      observationId: observation_id,
      dataType: "BOOLEAN",
      environment: Rails.env
    }.compact)
  end

  def trace_ids
    ids = []
    cursor = nil

    loop do
      body = get("/api/public/v2/observations", { limit: PAGE_LIMIT, cursor: cursor }.compact)
      data = body.fetch("data")
      break if data.empty?

      ids.concat(data.filter_map { |observation| observation["traceId"] })
      cursor = body.dig("meta", "cursor")
      break if cursor.blank?
    end

    ids.uniq
  end

  def delete_traces(trace_ids)
    delete("/api/public/traces", { traceIds: trace_ids })
  end

  private

  def host
    @host ||= URI(ENV.fetch("LANGFUSE_HOST", "http://localhost:3000"))
  end

  def get(path, params = {})
    request = Net::HTTP::Get.new("#{path}?#{URI.encode_www_form(params)}")
    perform(request)
  end

  def post(path, body)
    request = Net::HTTP::Post.new(path, "Content-Type" => "application/json")
    request.body = body.to_json
    perform(request)
  end

  def delete(path, body)
    request = Net::HTTP::Delete.new(path, "Content-Type" => "application/json")
    request.body = body.to_json
    perform(request)
  end

  def perform(request)
    request.basic_auth(ENV.fetch("LANGFUSE_PUBLIC_KEY"), ENV.fetch("LANGFUSE_SECRET_KEY"))
    response = Net::HTTP.start(host.host, host.port, use_ssl: host.scheme == "https") { |http| http.request(request) }
    raise "Langfuse API error (#{response.code}): #{response.body}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  end
end
