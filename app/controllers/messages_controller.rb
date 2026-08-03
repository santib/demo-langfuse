class MessagesController < ApplicationController
  before_action :set_chat

  def create
    content = params.dig(:message, :content)
    if content.present?
      ChatResponseJob.perform_later(@chat.id, content)

      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to @chat }
      end
    end
  end

  def feedback
    message = @chat.messages.find(params[:id])
    message.update!(feedback: params[:value] == "up")

    LangfuseClient.new.create_score(
      name: "user-feedback",
      value: message.feedback? ? 1 : 0,
      trace_id: message.trace_id,
      comment: "from #{current_user_identifier}"
    )

    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace(message, partial: message.to_partial_path, locals: { message: message }) }
      format.html { redirect_to @chat }
    end
  end

  private

  def set_chat
    @chat = Chat.find(params[:chat_id])
  end
end
