import { Navigate } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';

export default function DashboardRedirect() {
  const { currentUser } = useAuth();

  if (currentUser?.user_type === 'librarian') {
    return <Navigate to="/dashboard/librarian" replace />;
  }

  return <Navigate to="/dashboard/member" replace />;
}
