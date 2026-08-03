class DatasetItem
  def initialize(data)
    @data = data
  end

  def id
    @data["id"]
  end

  def dataset_id
    @data["datasetId"]
  end

  def input
    @data["input"]
  end

  def expected_output
    @data["expectedOutput"]
  end

  def metadata
    @data["metadata"] || {}
  end

  def history
    metadata["history"]
  end

  def tool_results
    metadata["tool_results"]
  end

  def expected_tools
    Array(metadata["expected_tools"]).map { |tool| tool["name"] }
  end

  def question
    case input
    when Hash then input["question"]
    when Array then last_user_text
    else input.to_s
    end
  end

  private

  def last_user_text
    message = input.reverse.find { |candidate| candidate["role"] == "user" }
    return if message.nil?

    message["content"].presence || text_from_parts(message)
  end

  def text_from_parts(message)
    Array(message["parts"])
      .filter_map { |part| part["content"] if part["type"] == "text" }
      .join("\n")
      .presence
  end
end
