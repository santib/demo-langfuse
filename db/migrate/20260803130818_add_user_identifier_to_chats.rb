class AddUserIdentifierToChats < ActiveRecord::Migration[8.1]
  def change
    add_column :chats, :user_identifier, :string
  end
end
