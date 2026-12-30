class CreateSupportDesk < ActiveRecord::Migration[8.1]
  def change
    create_table :companies do |t|
      t.string :name, null: false
      t.string :phone
      t.timestamps
    end

    create_table :users do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.string :password_digest, null: false
      t.string :role, null: false, default: "customer"
      t.references :company, foreign_key: true
      t.string :phone
      t.timestamps
    end
    add_index :users, :email, unique: true
    add_index :users, :role

    create_table :machines do |t|
      t.references :company, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :model, null: false
      t.string :serial, null: false
      t.string :location
      t.timestamps
    end
    add_index :machines, :serial, unique: true
    add_index :machines, :kind

    create_table :requests do |t|
      t.references :company, null: false, foreign_key: true
      t.references :machine, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :assignee, foreign_key: { to_table: :users }
      t.string :subject, null: false
      t.text :body, null: false
      t.string :status, null: false, default: "open"
      t.datetime :awaiting_since
      t.datetime :answered_at
      t.datetime :late_at
      t.timestamps
    end
    add_index :requests, :status
    add_index :requests, :late_at
    add_index :requests, :created_at
    add_index :requests, "to_tsvector('english', coalesce(subject, '') || ' ' || coalesce(body, ''))",
      using: :gin, name: "index_requests_on_search"

    create_table :messages do |t|
      t.references :request, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false
      t.boolean :internal, null: false, default: false
      t.timestamps
    end
    add_index :messages, :internal
    add_index :messages, "to_tsvector('english', coalesce(body, ''))",
      using: :gin, name: "index_messages_on_search"

    create_table :saved_answers do |t|
      t.string :title, null: false
      t.text :body, null: false
      t.string :category
      t.timestamps
    end

    create_table :help_articles do |t|
      t.string :title, null: false
      t.string :category
      t.text :summary
      t.text :body, null: false
      t.boolean :published, null: false, default: true
      t.timestamps
    end
    add_index :help_articles,
      "to_tsvector('english', coalesce(title, '') || ' ' || coalesce(summary, '') || ' ' || coalesce(body, ''))",
      using: :gin, name: "index_help_articles_on_search"

    create_table :outbound_emails do |t|
      t.references :request, foreign_key: true
      t.references :message, foreign_key: true
      t.string :to, null: false
      t.string :subject, null: false
      t.text :body, null: false
      t.string :status, null: false, default: "sent"
      t.timestamps
    end
  end
end
