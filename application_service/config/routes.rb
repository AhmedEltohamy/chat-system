Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :applications, param: :token, only: [:create, :show, :index, :update] do
      end
    end
  end
end
