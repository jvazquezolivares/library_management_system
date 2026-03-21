import { Navigate, Outlet } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';

const dashboardByRole = {
  member: '/dashboard/member',
  librarian: '/dashboard/librarian',
};

export default function RequireRole({ role }) {
  const { currentUser } = useAuth();

  if (currentUser?.user_type !== role) {
    const redirect = dashboardByRole[currentUser?.user_type] || '/login';
    return <Navigate to={redirect} replace />;
  }

  return <Outlet />;
}
