Rails.application.routes.draw do
  root "help_articles#index"

  get "help", to: "help_articles#index", as: :help_articles
  get "help/:id", to: "help_articles#show", as: :help_article

  get "sign_in", to: "sessions#new"
  post "sign_in", to: "sessions#create"
  delete "sign_out", to: "sessions#destroy"

  get "up", to: "rails/health#show", as: :rails_health_check

  resources :requests, only: %i[index new create show] do
    member do
      post :reopen
    end
    resources :messages, only: :create, controller: "request_messages"
    resources :attachments, only: :show, controller: "attachments" do
      get :preview, on: :member
    end
  end

  namespace :team do
    root "overview#show"
    resources :requests, only: %i[index show] do
      member do
        patch :assign
        patch :status
      end
      resources :messages, only: :create, controller: "request_messages"
    end
    resources :customers, only: %i[index show]
    resources :emails, only: %i[index]
  end
end
