import React from 'react';
import { Anchor, Disc, ChevronRight, Clock, MapPin, Fish, ArrowUpRight, Calendar } from 'lucide-react';

export const HistoryEntries = ({ onSessionClick }: { onSessionClick: (session: any) => void }) => {
  // Mock Data
  const recentPhotos = [
    'https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=300',
    'https://images.unsplash.com/photo-1580216738917-7401d90470b1?auto=format&fit=crop&q=80&w=300',
    'https://images.unsplash.com/photo-1522069169874-c58ec4b76be5?auto=format&fit=crop&q=80&w=300',
    'https://images.unsplash.com/photo-1599488615731-7e5c2823528c?auto=format&fit=crop&q=80&w=300',
  ];

  const sessions = [
    {
      id: 1,
      date: '5 sty',
      location: 'Kanał Żerański',
      image: 'https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=300',
      duration: '4h 20m',
      count: 12,
      topSpecies: 'Szczupak',
      type: 'Spinning'
    },
    {
      id: 2,
      date: '4 sty',
      location: 'Jezioro Zegrzyńskie',
      image: 'https://images.unsplash.com/photo-1580216738917-7401d90470b1?auto=format&fit=crop&q=80&w=300',
      duration: '2h 15m',
      count: 5,
      topSpecies: 'Płoć',
      type: 'Spławik'
    },
    {
        id: 3,
        date: '2 sty',
        location: 'Wisła, Warszawa',
        image: 'https://images.unsplash.com/photo-1522069169874-c58ec4b76be5?auto=format&fit=crop&q=80&w=300',
        duration: '6h 00m',
        count: 8,
        topSpecies: 'Leszcz',
        type: 'Grunt'
      }
  ];

  return (
    <div className="flex flex-col gap-8 pb-8">
      
      {/* 1. Stats Cards */}
      <div className="grid grid-cols-2 gap-4">
        {/* Card 1: Sessions */}
        <div className="bg-gradient-to-br from-[#1F2B48] to-[#0f1729] p-5 rounded-[2rem] border border-white/5 relative overflow-hidden group shadow-lg">
            <div className="relative z-10 flex flex-col h-full justify-between gap-4">
                <div className="w-10 h-10 rounded-full bg-[#2A3C5E]/50 flex items-center justify-center border border-white/5">
                    <Anchor size={20} className="text-[#5B8DEF]" />
                </div>
                <div>
                    <span className="text-4xl font-bold text-white tracking-tight leading-none block">50</span>
                    <span className="text-xs font-medium text-slate-400 mt-1 block">Wyprawy</span>
                </div>
            </div>
             {/* Glow */}
             <div className="absolute top-0 right-0 w-32 h-32 bg-[#426BC2]/5 blur-[40px] rounded-full pointer-events-none" />
        </div>

        {/* Card 2: Caught Fish */}
        <div className="bg-gradient-to-br from-[#426BC2] to-[#2A4A8F] p-5 rounded-[2rem] border border-white/10 relative overflow-hidden group shadow-lg shadow-blue-900/20">
            <div className="relative z-10 flex flex-col h-full justify-between gap-4">
                <div className="w-10 h-10 rounded-full bg-white/20 flex items-center justify-center border border-white/10 backdrop-blur-sm">
                    <Disc size={20} className="text-white" />
                </div>
                <div>
                    <span className="text-4xl font-bold text-white tracking-tight leading-none block">142</span>
                    <span className="text-xs font-medium text-blue-100 mt-1 block">Złowione ryby</span>
                </div>
            </div>
            {/* Decor */}
            <div className="absolute -bottom-8 -right-8 text-white/5 transform rotate-12">
                <Fish size={100} />
            </div>
        </div>
      </div>

      {/* 2. Recent Photos */}
      <div>
        <div className="flex justify-between items-center mb-4 px-1">
            <h3 className="text-lg font-bold text-white tracking-tight">Galeria</h3>
            <button className="flex items-center gap-1 text-xs font-bold text-[#5B8DEF] hover:text-[#7CA6FF] transition-colors">
                Więcej <ArrowUpRight size={14} />
            </button>
        </div>
        <div className="flex gap-3 overflow-x-auto pb-4 -mx-4 px-4 scrollbar-hide">
            {recentPhotos.map((url, index) => (
                <div key={index} className="shrink-0 w-28 h-36 rounded-2xl overflow-hidden border border-white/5 relative group shadow-md cursor-pointer">
                    <img src={url} alt={`Recent ${index}`} className="w-full h-full object-cover group-hover:scale-110 transition-transform duration-700 ease-out" />
                    <div className="absolute inset-0 bg-gradient-to-t from-black/40 to-transparent opacity-0 group-hover:opacity-100 transition-opacity" />
                </div>
            ))}
            <div className="shrink-0 w-28 h-36 rounded-2xl border border-white/5 bg-[#1F2B48]/50 flex flex-col gap-2 items-center justify-center text-slate-400 cursor-pointer hover:bg-[#1F2B48] transition-colors">
                <div className="w-8 h-8 rounded-full bg-white/5 flex items-center justify-center">
                    <ArrowUpRight size={16} />
                </div>
                <span className="text-xs font-bold">Zobacz</span>
            </div>
        </div>
      </div>

      {/* 3. Trip History */}
      <div>
         <h3 className="text-lg font-bold text-white mb-4 px-1">Ostatnie wyprawy</h3>
         <div className="flex flex-col gap-4">
             {sessions.map((session) => (
                 <div 
                    key={session.id} 
                    onClick={() => onSessionClick(session)}
                    className="group relative h-28 rounded-[2rem] overflow-hidden cursor-pointer shadow-lg border border-white/5"
                 >
                     {/* Background Image */}
                     <img 
                        src={session.image} 
                        alt={session.location} 
                        className="absolute inset-0 w-full h-full object-cover transition-transform duration-700 group-hover:scale-105" 
                     />
                     
                     {/* Gradient Overlay */}
                     <div className="absolute inset-0 bg-gradient-to-r from-[#0B1121] via-[#0B1121]/80 to-transparent" />

                     {/* Content */}
                     <div className="absolute inset-0 p-5 flex flex-col justify-center">
                         <div className="flex justify-between items-start mb-1">
                             <div>
                                 <div className="flex items-center gap-2 mb-1">
                                    <span className="px-2 py-0.5 rounded-md bg-[#426BC2] text-[10px] font-bold text-white shadow-sm">
                                        {session.type}
                                    </span>
                                    <span className="text-[10px] font-medium text-slate-400 flex items-center gap-1">
                                        <Calendar size={10} /> {session.date}
                                    </span>
                                 </div>
                                 <h4 className="text-lg font-bold text-white truncate leading-tight w-48">{session.location}</h4>
                             </div>
                             
                             {/* Stats Badge */}
                             <div className="flex flex-col items-end">
                                 <span className="text-2xl font-bold text-white leading-none">{session.count}</span>
                                 <span className="text-[10px] font-medium text-slate-400">sztuk</span>
                             </div>
                         </div>
                         
                         <div className="flex items-center gap-3 text-xs text-slate-300 font-medium mt-auto">
                             <div className="flex items-center gap-1.5">
                                 <Clock size={12} className="text-[#5B8DEF]" />
                                 <span>{session.duration}</span>
                             </div>
                             <div className="w-1 h-1 rounded-full bg-white/20" />
                             <div className="flex items-center gap-1.5">
                                 <Fish size={12} className="text-[#5B8DEF]" />
                                 <span>{session.topSpecies}</span>
                             </div>
                         </div>
                     </div>
                 </div>
             ))}
         </div>
      </div>

    </div>
  );
};
