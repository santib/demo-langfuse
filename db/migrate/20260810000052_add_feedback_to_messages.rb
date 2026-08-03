class AddFeedbackToMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :messages, :trace_id, :string
    add_column :messages, :feedback, :boolean
  end
end
