Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  namespace :api do
    namespace :v1 do
      resources :chats, param: :chat_number, only: [:create, :show, :index] do
      end
    end
  end
end
