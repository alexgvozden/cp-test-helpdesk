class AddVisitWindowToRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :requests, :visit_window, :string
  end
end
