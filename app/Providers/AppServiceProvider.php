<?php

namespace App\Providers;

use App\Models\User;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Thư quên mật khẩu bằng tiếng Việt, trỏ về trang /dat-lai-mat-khau.
        ResetPassword::toMailUsing(function (User $user, string $token): MailMessage {
            $minutes = config('auth.passwords.users.expire');

            return (new MailMessage)
                ->subject('Đặt lại mật khẩu Quản Lý Bé')
                ->greeting('Chào bố mẹ,')
                ->line("Có yêu cầu đặt lại mật khẩu cho tài khoản Quản Lý Bé của {$user->email}.")
                ->action('Đặt mật khẩu mới', route('password.reset', ['token' => $token, 'email' => $user->email]))
                ->line("Đường dẫn dùng được trong $minutes phút. Đặt xong, mọi máy của bố mẹ đang đăng nhập "
                    .'tài khoản này phải đăng nhập lại; máy của bé vẫn được giám sát như cũ.')
                ->line('Nếu không phải bạn yêu cầu, hãy bỏ qua thư này. Mật khẩu cũ vẫn dùng được.')
                ->salutation('Quản Lý Bé · VinBS');
        });
    }
}
