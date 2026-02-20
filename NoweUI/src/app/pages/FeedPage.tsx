import React, { useState } from 'react';
import { MessageCircle, Share2, Flag, Info, MapPin, Fish, User, Heart } from 'lucide-react';
import { BottomNav } from '../components/layout/BottomNav';

interface FeedItem {
  id: string;
  image: string;
  user: string;
  userAvatar?: string;
  location: string;
  distance: string;
  likes: number;
  comments: number;
  description: string;
  timeAgo: string;
}

const FEED_ITEMS: FeedItem[] = [
  {
    id: '1',
    image: 'https://images.unsplash.com/photo-1577033580554-4a52029705d9?auto=format&fit=crop&q=80&w=600',
    user: 'Wędkarz#101',
    userAvatar: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&q=80&w=100',
    location: 'Jezioro Zegrzyńskie',
    distance: '33.9 km',
    likes: 124,
    comments: 12,
    description: '', // Removed text
    timeAgo: '2 dni temu'
  },
  {
    id: '2',
    image: 'https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=600',
    user: 'SzczupakMaster',
    userAvatar: 'https://images.unsplash.com/photo-1599566150163-29194dcaad36?auto=format&fit=crop&q=80&w=100',
    location: 'Wisła, Warszawa',
    distance: '5.2 km',
    likes: 89,
    comments: 5,
    description: '', // Removed text
    timeAgo: '5 godz. temu'
  }
];

interface FeedPageProps {
  onNavigate?: (page: string) => void;
}

export const FeedPage = ({ onNavigate }: FeedPageProps) => {
  const [activeTab, setActiveTab] = useState<'popular' | 'nearby'>('nearby');
  
  const handleNavigate = (page: string) => {
      if (onNavigate) onNavigate(page);
  };

  return (
    <div className="h-screen bg-black relative overflow-hidden font-sans">
      
      {/* Feed Scroll Container */}
      <div className="h-full overflow-y-scroll snap-y snap-mandatory scrollbar-hide">
        {FEED_ITEMS.map((item) => (
          <FeedItemView key={item.id} item={item} />
        ))}
        {/* Padding for bottom nav */}
        <div className="h-20 snap-align-none" />
      </div>

      {/* Top Floating Tabs */}
      <div className="absolute top-12 left-0 right-0 flex justify-center z-40">
         <div className="bg-black/30 backdrop-blur-xl rounded-full p-1.5 flex border border-white/10 shadow-lg">
             <button 
                onClick={() => setActiveTab('popular')}
                className={`px-6 py-2.5 rounded-full text-xs font-bold transition-all duration-300 ${activeTab === 'popular' ? 'bg-white/10 text-white shadow-sm ring-1 ring-white/20' : 'text-slate-400 hover:text-white'}`}
             >
                Popularne
             </button>
             <button 
                onClick={() => setActiveTab('nearby')}
                className={`px-6 py-2.5 rounded-full text-xs font-bold transition-all duration-300 ${activeTab === 'nearby' ? 'bg-white/10 text-white shadow-sm ring-1 ring-white/20' : 'text-slate-400 hover:text-white'}`}
             >
                50 km
             </button>
         </div>
      </div>

      <BottomNav activePage="feed" onNavigate={handleNavigate} />
    </div>
  );
};

const FeedItemView = ({ item }: { item: FeedItem }) => {
    return (
        <div className="h-screen w-full relative snap-start shrink-0">
             <img 
                src={item.image} 
                alt="Feed" 
                className="w-full h-full object-cover" 
             />
             
             {/* Improved Gradients */}
             <div className="absolute inset-0 bg-gradient-to-b from-black/40 via-transparent to-black/80 pointer-events-none" />
             <div className="absolute bottom-0 left-0 right-0 h-1/2 bg-gradient-to-t from-[#0B1121] via-[#0B1121]/50 to-transparent opacity-90 pointer-events-none" />

             {/* Content Overlay */}
             <div className="absolute inset-0 pt-20 pb-28 flex flex-col justify-between px-4 z-10 pointer-events-none">
                 
                 {/* Top Info (Empty) */}
                 <div className="pointer-events-auto flex justify-end px-2" />

                 <div className="flex items-end justify-between pointer-events-auto">
                     
                    {/* Left Actions (Secondary) - Info Button */}
                     <div className="flex flex-col gap-4 items-center pb-2 pr-2">
                         <div className="w-12 h-12 rounded-2xl bg-[#5B8DEF] flex items-center justify-center text-white shadow-lg shadow-blue-900/40 border border-white/20 active:scale-95 transition-transform">
                             <Info size={24} />
                         </div>
                     </div>

                     {/* Center-Left Info Section */}
                     <div className="flex-1 pr-6 pb-2 flex flex-col items-start text-left">
                        
                        {/* User Info with Avatar - Aligned to Left Edge */}
                        <div className="flex items-center gap-3 mb-2 px-1">
                             <div className="w-12 h-12 rounded-full border-2 border-white/20 overflow-hidden shadow-md">
                                 {item.userAvatar ? (
                                     <img src={item.userAvatar} alt={item.user} className="w-full h-full object-cover" />
                                 ) : (
                                     <div className="w-full h-full bg-slate-700 flex items-center justify-center">
                                         <User size={24} className="text-white" />
                                     </div>
                                 )}
                             </div>
                             <div className="flex flex-col items-start drop-shadow-md">
                                 <span className="text-white font-bold text-base leading-tight">{item.user}</span>
                                 <span className="text-[11px] text-blue-200 font-medium">{item.timeAgo}</span>
                             </div>
                        </div>

                        {/* Location Badge */}
                        <div className="flex items-center gap-2 mt-1 ml-1">
                             <MapPin size={14} className="text-[#5B8DEF] drop-shadow-md" />
                             <span className="text-blue-100 text-xs font-bold drop-shadow-md">{item.location}</span>
                             <span className="text-blue-200/50">•</span>
                             <span className="text-white text-xs font-bold drop-shadow-md">{item.distance}</span>
                        </div>
                     </div>

                     {/* Right Actions (Primary Interactions) */}
                     <div className="flex flex-col gap-6 items-center pb-2">
                        <ActionButton 
                            icon={<Fish size={28} className="text-[#FF4D8C] fill-[#FF4D8C]" />} 
                            label={item.likes.toString()} 
                            active 
                        />
                        <ActionButton 
                            icon={<MessageCircle size={26} className="text-white" />} 
                            label="Koment." 
                            filled
                        />
                        <ActionButton 
                            icon={<Share2 size={24} className="text-white" />} 
                            label="Udost." 
                            filled
                        />
                        <ActionButton 
                            icon={<Flag size={20} className="text-slate-300" />} 
                            label="Zgłoś" 
                            filled 
                            small
                        />
                     </div>
                 </div>
             </div>
        </div>
    );
};

const ActionButton = ({ icon, label, filled = false, small = false, active = false }: { icon: React.ReactNode, label?: string, filled?: boolean, small?: boolean, active?: boolean }) => {
    
    // Glassmorphism styling based on "filled" state
    const bgClass = filled 
        ? 'bg-black/20 backdrop-blur-md border-white/10' 
        : 'bg-transparent border-transparent';
    
    const activeClass = active ? 'border-pink-500/50 bg-pink-500/10' : '';

    const sizeClass = small ? 'w-10 h-10' : 'w-12 h-12';

    return (
        <div className="flex flex-col items-center gap-1.5 group">
            <button className={`${sizeClass} rounded-2xl ${bgClass} ${activeClass} border flex items-center justify-center text-white shadow-lg active:scale-90 transition-transform group-hover:bg-white/10`}>
                {icon}
            </button>
            {label && <span className="text-[10px] font-bold text-white drop-shadow-md tracking-wide">{label}</span>}
        </div>
    );
}
