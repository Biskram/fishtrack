import React from 'react';
import { ChevronLeft, Disc, LayoutGrid, Ruler, Weight, Lock, Share2, MoreVertical, Calendar, Clock, MapPin } from 'lucide-react';

export const SessionDetailModal = ({ session, onClose }: { session: any, onClose: () => void }) => {
  if (!session) return null;

  return (
    <div className="fixed inset-0 z-50 bg-[#0B1121] overflow-y-auto animate-in fade-in slide-in-from-bottom-10 duration-300">
      
      {/* Hero Header */}
      <div className="relative h-[45vh] w-full">
         <img 
           src={session.image} 
           alt={session.location} 
           className="w-full h-full object-cover"
         />
         <div className="absolute inset-0 bg-gradient-to-b from-black/30 via-transparent to-[#0B1121]" />
         
         {/* Top Nav */}
         <div className="absolute top-0 inset-x-0 p-4 flex justify-between items-center z-20 pt-14">
             <button 
               onClick={onClose} 
               className="w-10 h-10 rounded-full bg-black/20 backdrop-blur-md border border-white/10 flex items-center justify-center text-white hover:bg-black/40 transition-colors"
             >
               <ChevronLeft size={20} />
             </button>
             <div className="flex gap-2">
                <button className="w-10 h-10 rounded-full bg-black/20 backdrop-blur-md border border-white/10 flex items-center justify-center text-white hover:bg-black/40 transition-colors">
                   <Share2 size={18} />
                </button>
             </div>
         </div>

         {/* Bottom Hero Info */}
         <div className="absolute bottom-0 inset-x-0 p-6 z-20 flex flex-col gap-3">
             <div className="flex items-center gap-2">
                 <span className="px-2.5 py-1 rounded-lg bg-[#426BC2] text-[10px] font-bold text-white shadow-lg shadow-blue-900/20 border border-white/10">
                     {session.type}
                 </span>
                 <span className="px-2.5 py-1 rounded-lg bg-black/30 backdrop-blur-md text-[10px] font-bold text-white border border-white/10 flex items-center gap-1.5">
                     <Calendar size={10} /> {session.date}
                 </span>
             </div>
             
             <h1 className="text-3xl font-bold text-white leading-tight">{session.location}</h1>
             
             <div className="flex items-center gap-4 text-slate-300 text-sm font-medium">
                 <div className="flex items-center gap-1.5">
                     <Clock size={14} className="text-[#5B8DEF]" />
                     <span>{session.duration}</span>
                 </div>
                 <div className="w-1 h-1 rounded-full bg-slate-500" />
                 <div className="flex items-center gap-1.5">
                     <MapPin size={14} className="text-[#5B8DEF]" />
                     <span>Mazowieckie, PL</span>
                 </div>
             </div>
         </div>
      </div>

      <div className="px-4 -mt-4 relative z-30 pb-20 flex flex-col gap-6">
        
        {/* Stats Strip */}
        <div className="bg-[#1F2B48] rounded-[2rem] p-1 border border-white/5 flex shadow-xl shadow-black/20">
            <StatStripItem label="Sztuk" value={session.count} isFirst />
            <div className="w-px bg-white/5 my-3" />
            <StatStripItem label="Gatunki" value="3" />
            <div className="w-px bg-white/5 my-3" />
            <StatStripItem label="Największa" value="101 cm" />
        </div>

        {/* Catch List */}
        <div>
            <div className="flex justify-between items-end mb-4 px-2">
                <h3 className="text-lg font-bold text-white">Złowione okazy</h3>
                <span className="text-xs font-medium text-slate-400">Sortuj wg wagi</span>
            </div>

            <div className="flex flex-col gap-3">
                {/* Item 1 - Big Catch */}
                <div className="bg-[#1F2B48] p-3 rounded-[1.5rem] border border-white/5 flex gap-4 items-center shadow-md">
                    <div className="w-20 h-20 rounded-2xl overflow-hidden shrink-0 relative">
                        <img src={session.image} className="w-full h-full object-cover" alt="Fish" />
                        <div className="absolute top-1.5 left-1.5 bg-[#426BC2] text-[8px] font-bold text-white px-1.5 py-0.5 rounded shadow-sm">
                            PB
                        </div>
                    </div>
                    <div className="flex-1 min-w-0">
                        <div className="flex justify-between items-start mb-1">
                            <h4 className="text-base font-bold text-white">{session.topSpecies}</h4>
                            <span className="text-base font-bold text-[#5B8DEF]">15.2 kg</span>
                        </div>
                        <div className="flex gap-2">
                            <Badge icon={<Ruler size={10} />} label="101 cm" />
                            <Badge icon={<Clock size={10} />} label="14:30" />
                        </div>
                    </div>
                </div>

                {/* Item 2 */}
                <div className="bg-[#1F2B48] p-3 rounded-[1.5rem] border border-white/5 flex gap-4 items-center shadow-sm opacity-80">
                    <div className="w-16 h-16 rounded-2xl overflow-hidden shrink-0 relative grayscale opacity-70">
                         <img src="https://images.unsplash.com/photo-1599488615731-7e5c2823528c?auto=format&fit=crop&q=80&w=300" className="w-full h-full object-cover" alt="Fish" />
                    </div>
                    <div className="flex-1 min-w-0">
                         <div className="flex justify-between items-center mb-1">
                            <h4 className="text-sm font-bold text-white">Leszcz</h4>
                            <span className="text-sm font-bold text-slate-300">2.1 kg</span>
                        </div>
                        <div className="flex gap-2">
                            <Badge icon={<Ruler size={10} />} label="45 cm" />
                        </div>
                    </div>
                </div>

                 {/* Item 3 */}
                 <div className="bg-[#1F2B48] p-3 rounded-[1.5rem] border border-white/5 flex gap-4 items-center shadow-sm opacity-80">
                    <div className="w-16 h-16 rounded-2xl overflow-hidden shrink-0 relative grayscale opacity-70">
                         <img src="https://images.unsplash.com/photo-1522069169874-c58ec4b76be5?auto=format&fit=crop&q=80&w=300" className="w-full h-full object-cover" alt="Fish" />
                    </div>
                    <div className="flex-1 min-w-0">
                         <div className="flex justify-between items-center mb-1">
                            <h4 className="text-sm font-bold text-white">Sandacz</h4>
                            <span className="text-sm font-bold text-slate-300">4.5 kg</span>
                        </div>
                        <div className="flex gap-2">
                            <Badge icon={<Ruler size={10} />} label="70 cm" />
                        </div>
                    </div>
                </div>

            </div>
        </div>

      </div>

    </div>
  );
};

const StatStripItem = ({ label, value, isFirst }: any) => (
    <div className="flex-1 py-3 flex flex-col items-center justify-center">
        <span className="text-[10px] font-bold text-slate-400 uppercase tracking-wide mb-0.5">{label}</span>
        <span className={`text-lg font-bold ${isFirst ? 'text-[#5B8DEF]' : 'text-white'}`}>{value}</span>
    </div>
);

const Badge = ({ icon, label }: any) => (
    <div className="flex items-center gap-1 px-2 py-1 rounded-md bg-[#0B1121] border border-white/5 text-[10px] font-bold text-slate-300">
        {icon}
        <span>{label}</span>
    </div>
);
