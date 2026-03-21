import { useState, useEffect } from 'react';
import api from '@/api/axios';
import BorrowingRow from '@/components/BorrowingRow';
import { Loader2, BookOpen } from 'lucide-react';

export default function MemberDashboardPage() {
  const [borrowings, setBorrowings] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    async function fetchDashboard() {
      try {
        const response = await api.get('/api/v1/dashboards/member');
        setBorrowings(response.data.active_borrowings);
      } catch {
        setError('Failed to load dashboard. Please try again.');
      } finally {
        setLoading(false);
      }
    }
    fetchDashboard();
  }, []);

  return (
    <div className="min-h-screen bg-background">
      <div className="mx-auto max-w-3xl px-4 py-8">
        <h1 className="text-2xl font-bold mb-6">My Borrowings</h1>

        {error && (
          <p className="text-sm text-destructive text-center py-8" role="alert">
            {error}
          </p>
        )}

        {loading ? (
          <div className="flex items-center justify-center py-16">
            <Loader2 className="size-8 animate-spin text-muted-foreground" />
          </div>
        ) : borrowings.length === 0 ? (
          <div className="flex flex-col items-center justify-center py-16 text-muted-foreground">
            <BookOpen className="size-12 mb-3" />
            <p>No active borrowings.</p>
          </div>
        ) : (
          <div className="space-y-3">
            {borrowings.map((borrowing) => (
              <BorrowingRow key={borrowing.id} borrowing={borrowing} />
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
