Rails.application.routes.draw do
  root "home#index"

  get  "login",  to: "sessions#new",     as: :login
  post "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout
  get  "auth/verify", to: "auth#verify",  as: :auth_verify

  resources :bets, only: [:index, :create, :update] do
    collection { get :history }
  end

  resources :rankings, only: [:index]

  namespace :admin do
    resources :championships do
      member { post :sync }
    end
    resources :matches, only: [:index, :edit, :update]
    resources :users, only: [:index, :new, :create, :update]
    resource  :pot, only: [:show] do
      collection { get :report }
    end
    resources :payments, only: [:update]
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
