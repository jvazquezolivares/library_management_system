import { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import api from '@/api/axios';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { ArrowLeft } from 'lucide-react';

export default function CreateBookPage() {
  const navigate = useNavigate();
  const [saving, setSaving] = useState(false);
  const [errors, setErrors] = useState({});
  const [generalError, setGeneralError] = useState('');
  const [form, setForm] = useState({
    title: '',
    author: '',
    genre: '',
    isbn: '',
    total_copies: 1,
    image_url: '',
  });

  function handleChange(e) {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: name === 'total_copies' ? Number(value) : value }));
  }

  async function handleSubmit(e) {
    e.preventDefault();
    setSaving(true);
    setErrors({});
    setGeneralError('');

    try {
      const payload = { ...form };
      if (!payload.image_url) delete payload.image_url;
      const response = await api.post('/api/v1/books', { book: payload });
      navigate(`/books/${response.data.id}`);
    } catch (err) {
      const data = err.response?.data;
      if (data?.errors && typeof data.errors === 'object') {
        setErrors(data.errors);
      } else {
        setGeneralError(data?.error || 'Failed to create book.');
      }
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="min-h-screen bg-background">
      <div className="mx-auto max-w-lg px-4 py-8">
        <Button variant="ghost" size="sm" asChild className="mb-6">
          <Link to="/books">
            <ArrowLeft className="size-4 mr-2" />
            Back to Books
          </Link>
        </Button>

        <Card>
          <CardHeader>
            <CardTitle>Add New Book</CardTitle>
          </CardHeader>
          <CardContent>
            <form onSubmit={handleSubmit} className="space-y-4">
              {generalError && (
                <p className="text-sm text-destructive" role="alert">{generalError}</p>
              )}

              {['title', 'author', 'genre', 'isbn'].map((field) => (
                <div key={field} className="space-y-2">
                  <Label htmlFor={field} className="capitalize">{field}</Label>
                  <Input
                    id={field}
                    name={field}
                    value={form[field]}
                    onChange={handleChange}
                    required
                    aria-invalid={!!errors[field]}
                    aria-describedby={errors[field] ? `${field}-error` : undefined}
                  />
                  {errors[field] && (
                    <p id={`${field}-error`} className="text-sm text-destructive">
                      {Array.isArray(errors[field]) ? errors[field].join(', ') : errors[field]}
                    </p>
                  )}
                </div>
              ))}

              <div className="space-y-2">
                <Label htmlFor="total_copies">Total Copies</Label>
                <Input
                  id="total_copies"
                  name="total_copies"
                  type="number"
                  min="1"
                  value={form.total_copies}
                  onChange={handleChange}
                  required
                  aria-invalid={!!errors.total_copies}
                  aria-describedby={errors.total_copies ? 'total_copies-error' : undefined}
                />
                {errors.total_copies && (
                  <p id="total_copies-error" className="text-sm text-destructive">
                    {Array.isArray(errors.total_copies) ? errors.total_copies.join(', ') : errors.total_copies}
                  </p>
                )}
              </div>

              <div className="space-y-2">
                <Label htmlFor="image_url">Image URL</Label>
                <Input
                  id="image_url"
                  name="image_url"
                  type="url"
                  placeholder="https://example.com/cover.jpg"
                  value={form.image_url}
                  onChange={handleChange}
                  aria-invalid={!!errors.image_url}
                  aria-describedby={errors.image_url ? 'image_url-error' : undefined}
                />
                <p className="text-xs text-muted-foreground">
                  Optional. Leave blank to use the default cover from OpenLibrary.
                </p>
                {errors.image_url && (
                  <p id="image_url-error" className="text-sm text-destructive">
                    {Array.isArray(errors.image_url) ? errors.image_url.join(', ') : errors.image_url}
                  </p>
                )}
              </div>

              <Button type="submit" className="w-full" disabled={saving}>
                {saving ? 'Creating…' : 'Create Book'}
              </Button>
            </form>
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
