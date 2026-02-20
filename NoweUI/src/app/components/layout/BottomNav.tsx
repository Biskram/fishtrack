import React from 'react';
import { House, PlusCircle, FileText, Users, User } from 'lucide-react';

interface BottomNavProps {
  activePage: string;
  onNavigate: (page: string) => void;
}

export const BottomNav = ({ activePage, onNavigate }: BottomNavProps) => {
  return (
    <div className="fixed bottom-0 left-0 right-0 bg-[#0B1121]/90 backdrop-blur-md border-t border-white/5 px-6 py-4 z-50">
      <div className="flex justify-between items-center max-w-md mx-auto">
        <NavItem 
          icon={<House size={24} />} 
          label="Home" 
          isActive={activePage === 'home'} 
          onClick={() => onNavigate('home')}
        />
        <NavItem 
          icon={<PlusCircle size={24} />} 
          label="Połów" 
          isActive={activePage === 'catch'} 
          onClick={() => onNavigate('catch')}
        />
        <NavItem 
          icon={<FileText size={24} />} 
          label="Historia" 
          isActive={activePage === 'history'} 
          onClick={() => onNavigate('history')}
        />
        <NavItem 
          icon={<Users size={24} />} 
          label="Społeczność" 
          isActive={activePage === 'feed'} 
          onClick={() => onNavigate('feed')}
        />
        <NavItem 
          icon={<User size={24} />} 
          label="Profil" 
          isActive={activePage === 'profile'} 
          onClick={() => onNavigate('profile')}
        />
      </div>
    </div>
  );
};

const NavItem = ({ icon, label, isActive, onClick }: { icon: React.ReactNode; label: string; isActive?: boolean, onClick: () => void }) => {
  return (
    <button 
      onClick={onClick}
      className={`flex flex-col items-center gap-1 transition-colors ${isActive ? 'text-[#426BC2]' : 'text-slate-500 hover:text-slate-300'}`}
    >
      <div className={`${isActive ? 'bg-[#426BC2]/10 p-1 rounded-xl' : ''}`}>
        {icon}
      </div>
      <span className="text-[10px] font-bold">{label}</span>
    </button>
  );
};
