import React from 'react';
import { ProfileHeader } from '../components/profile/ProfileHeader';
import { ProfileCard } from '../components/profile/ProfileCard';
import { SpeciesList } from '../components/profile/SpeciesList';
import { BottomNav } from '../components/layout/BottomNav';

interface ProfilePageProps {
    onNavigate?: (page: string) => void;
}

export const ProfilePage = ({ onNavigate }: ProfilePageProps) => {
  const handleNavigate = (page: string) => {
      if (onNavigate) onNavigate(page);
  };

  return (
    <div className="min-h-screen bg-[#0B1121] font-sans pb-10 text-white">
       <ProfileHeader />
       <ProfileCard />
       <SpeciesList />
       <BottomNav activePage="profile" onNavigate={handleNavigate} />
    </div>
  );
};
