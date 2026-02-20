import React from 'react';
import { ChevronLeft, Ellipsis } from 'lucide-react';

export const ProfileHeader = () => {
  return (
    <div className="flex justify-between items-center p-4 pt-12 bg-transparent text-white sticky top-0 z-40 backdrop-blur-sm">
      <button className="p-2 hover:bg-white/10 rounded-full transition-colors">
        <ChevronLeft size={24} />
      </button>
      <h1 className="text-lg font-semibold tracking-wide">Profil wędkarza</h1>
      <button className="p-2 hover:bg-white/10 rounded-full transition-colors">
        <Ellipsis size={24} />
      </button>
    </div>
  );
};
