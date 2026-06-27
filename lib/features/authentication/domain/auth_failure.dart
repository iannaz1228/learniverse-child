/// Typed failures for the authentication layer.
sealed class AuthFailure {
  const AuthFailure(this.message);
  final String message;
}

class InvalidEmail extends AuthFailure {
  const InvalidEmail() : super('Please enter a valid email address.');
}

class WrongPassword extends AuthFailure {
  const WrongPassword() : super('Incorrect password. Please try again.');
}

class UserNotFound extends AuthFailure {
  const UserNotFound() : super('No account found with this email.');
}

class EmailAlreadyInUse extends AuthFailure {
  const EmailAlreadyInUse() : super('This email is already registered. Try logging in.');
}

class WeakPassword extends AuthFailure {
  const WeakPassword() : super('Password must be at least 6 characters.');
}

class NetworkError extends AuthFailure {
  const NetworkError() : super('No internet connection. Please check your network.');
}

class TooManyRequests extends AuthFailure {
  const TooManyRequests() : super('Too many attempts. Please wait a moment and try again.');
}

class UnknownError extends AuthFailure {
  const UnknownError([super.message = 'Something went wrong. Please try again.']);
}
