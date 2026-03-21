import { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import api from '@/api/axios';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';

export default function RegisterPage() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [userType, setUserType] = useState('member');
  const [errors, setErrors] = useState({});
  const [generalError, setGeneralError] = useState('');
  const [loading, setLoading] = useState(false);
  const { login } = useAuth();
  const navigate = useNavigate();

  async function handleSubmit(e) {
    e.preventDefault();
    setErrors({});
    setGeneralError('');
    setLoading(true);

    try {
      const response = await api.post('/api/v1/auth/sign_up', {
        user: { email, password, user_type: userType },
      });
      const { token, user } = response.data;
      login(token, user);
      navigate('/dashboard');
    } catch (err) {
      const status = err.response?.status;
      const data = err.response?.data;

      if (status === 422 && data?.errors) {
        // Devise returns errors as { field: ["msg", ...] }
        const fieldErrors = {};
        const generalMessages = [];

        for (const [field, messages] of Object.entries(data.errors)) {
          if (['email', 'password', 'user_type'].includes(field)) {
            fieldErrors[field] = messages;
          } else {
            generalMessages.push(...messages);
          }
        }

        setErrors(fieldErrors);
        if (generalMessages.length > 0) {
          setGeneralError(generalMessages.join('. '));
        }
      } else if (status === 401) {
        setGeneralError(data?.error || 'Authentication failed. Please check your credentials.');
      } else if (status === 409) {
        setGeneralError('An account with this email already exists.');
      } else if (!err.response) {
        setGeneralError('Unable to connect to the server. Please check your internet connection.');
      } else {
        setGeneralError(data?.error || `Registration failed (${status}). Please try again.`);
      }
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="min-h-screen flex items-center justify-center px-4">
      <Card className="w-full max-w-md">
        <CardHeader className="text-center">
          <CardTitle className="text-2xl">Create Account</CardTitle>
          <CardDescription>
            Register to start using the library
          </CardDescription>
        </CardHeader>
        <CardContent>
          <form onSubmit={handleSubmit} className="space-y-4">
            {generalError && (
              <p className="text-sm text-destructive text-center" role="alert">
                {generalError}
              </p>
            )}

            <div className="space-y-2">
              <Label htmlFor="email">Email</Label>
              <Input
                id="email"
                type="email"
                placeholder="you@example.com"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
                aria-invalid={!!errors.email}
                aria-describedby={errors.email ? 'email-error' : undefined}
              />
              {errors.email && (
                <p id="email-error" className="text-sm text-destructive">
                  {errors.email.join(', ')}
                </p>
              )}
            </div>

            <div className="space-y-2">
              <Label htmlFor="password">Password</Label>
              <Input
                id="password"
                type="password"
                placeholder="Minimum 8 characters"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                required
                minLength={8}
                aria-invalid={!!errors.password}
                aria-describedby={errors.password ? 'password-error' : undefined}
              />
              {errors.password && (
                <p id="password-error" className="text-sm text-destructive">
                  {errors.password.join(', ')}
                </p>
              )}
            </div>

            <div className="space-y-2">
              <Label htmlFor="user_type">Account Type</Label>
              <select
                id="user_type"
                value={userType}
                onChange={(e) => setUserType(e.target.value)}
                className="flex h-9 w-full rounded-md border border-input bg-transparent px-3 py-1 text-sm shadow-xs transition-colors placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring disabled:cursor-not-allowed disabled:opacity-50"
                aria-invalid={!!errors.user_type}
                aria-describedby={errors.user_type ? 'user-type-error' : undefined}
              >
                <option value="member">Member</option>
                <option value="librarian">Librarian</option>
              </select>
              {errors.user_type && (
                <p id="user-type-error" className="text-sm text-destructive">
                  {errors.user_type.join(', ')}
                </p>
              )}
            </div>

            <Button type="submit" className="w-full" size="lg" disabled={loading}>
              {loading ? 'Creating account…' : 'Register'}
            </Button>

            <p className="text-center text-sm text-muted-foreground">
              Already have an account?{' '}
              <Link to="/login" className="text-primary underline underline-offset-4 hover:text-primary/80">
                Sign In
              </Link>
            </p>
          </form>
        </CardContent>
      </Card>
    </div>
  );
}
