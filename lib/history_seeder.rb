class HistorySeeder
  def initialize(chat:, history:)
    @chat = chat
    @history = Array(history)
  end

  def seed!
    history.each_with_index { |entry, index| seed_entry(entry, index) }
  end

  private

  attr_reader :chat, :history

  def seed_entry(entry, index)
    case entry["role"]
    when "user", "assistant" then chat.add_message(role: entry["role"], content: entry["content"])
    when "tool_call" then seed_tool_call(entry, index)
    when "tool_result" then seed_tool_result(entry, index)
    end
  end

  def seed_tool_call(entry, index)
    tool_call = RubyLLM::ToolCall.new(
      id: tool_call_id(index), name: entry["name"], arguments: entry["arguments"] || {}
    )

    chat.add_message(role: :assistant, content: "", tool_calls: { tool_call.id => tool_call })
  end

  def seed_tool_result(entry, index)
    chat.add_message(role: :tool, content: entry["content"], tool_call_id: tool_call_id(index - 1))
  end

  def tool_call_id(index)
    "seed_#{index}"
  end
end
