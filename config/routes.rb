Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  resources :models, only: [ :index, :show ] do
    collection do
      post :refresh
    end
  end

  resources :chats do
    resources :messages, only: [ :create ] do
      member do
        post :feedback
      end
    end
  end

  root "chats#index"
end
