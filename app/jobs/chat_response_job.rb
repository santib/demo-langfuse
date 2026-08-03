class ChatResponseJob < ApplicationJob
  def perform(chat_id, content)
    chat = MathTutorAgent.find(chat_id)
    chat.to_llm.with_otel_attributes(
      "langfuse.user.id" => chat.user_identifier,
      "langfuse.session.id" => "chat-#{chat.id}"
    )
    chat.to_llm.after_message { record_trace_id(chat) }

    chat.ask(content) do |chunk|
      if chunk.content && !chunk.content.empty?
        message = chat.messages.last
        message.broadcast_append_chunk(chunk.content)
      end
    end
  end

  private

  def record_trace_id(chat)
    trace_id = OpenTelemetry::Trace.current_span.context.hex_trace_id

    chat.messages.reload.last.update!(trace_id: trace_id)
  end
end
