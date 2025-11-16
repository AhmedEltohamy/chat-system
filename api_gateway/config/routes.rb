Rails.application.routes.draw do

  namespace :api do
    namespace :v1 do
      get 'applications', to: 'applications#index'
      get 'applications/:token', to: 'applications#show'
      post 'applications', to: 'applications#create'
      patch 'applications/:token', to: 'applications#update'
      
      get 'applications/:token/chats', to: 'chats#index'
      post 'applications/:token/chats', to: 'chats#create'

      get 'applications/:token/chats/:chat_number/messages', to: 'messages#index'
      post 'applications/:token/chats/:chat_number/messages', to: 'messages#create'
      
    end
  end
 
end
