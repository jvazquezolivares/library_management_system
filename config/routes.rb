Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # Devise auth routes under /api/v1/auth
  devise_for :users,
             path: "api/v1/auth",
             path_names: {
               sign_in:  "sign_in",
               sign_out: "sign_out",
               registration: "sign_up"
             },
             controllers: {
               registrations: "api/v1/registrations",
               sessions:      "api/v1/sessions"
             }

  namespace :api do
    namespace :v1 do
      resources :books

      resources :borrowings, only: %i[index show create] do
        member do
          patch "return", action: :return_book
        end
      end

      namespace :dashboards do
        resource :member,    only: :show, controller: "member"
        resource :librarian, only: :show, controller: "librarian"
      end
    end
  end
end
