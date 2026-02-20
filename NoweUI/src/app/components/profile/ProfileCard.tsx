import React from 'react';
import { User, Image as ImageIcon, Users, Settings, Cog } from 'lucide-react';

export const ProfileCard = () => {
  return (
    <div className="px-4 mt-2 mb-6">
      <div className="bg-[#5B8DEF] rounded-[2.5rem] p-6 shadow-xl shadow-blue-900/20 relative overflow-hidden group">
        
        {/* Background Decorative Elements (from HomeSpotCard style) */}
        <div className="absolute top-0 inset-x-0 h-32 bg-gradient-to-b from-white/10 to-transparent pointer-events-none" />

        <div className="relative z-10 flex flex-col gap-6">
            
            {/* Top Row: Avatar & Main Info */}
            <div className="flex items-center gap-5">
                <div className="w-20 h-20 rounded-[1.5rem] bg-white/20 backdrop-blur-md border border-white/20 flex items-center justify-center shadow-lg relative shrink-0">
                    <User size={40} className="text-white" />
                </div>
                
                <div className="flex-1 min-w-0">
                    <div className="flex justify-between items-start">
                        <div>
                             <h2 className="text-2xl font-bold text-white leading-tight mb-1">Wędkarz#101</h2>
                             <p className="text-blue-100 text-sm font-medium opacity-90">Poziom 2 • Nowicjusz</p>
                        </div>
                        <button className="w-10 h-10 rounded-xl bg-[#1F2B48] flex items-center justify-center text-white/90 hover:bg-[#151e32] transition-colors shadow-sm">
                            <Settings size={20} />
                        </button>
                    </div>
                    
                    {/* XP Bar */}
                    <div className="mt-3 flex items-center gap-3">
                        <div className="h-2 flex-1 bg-black/10 rounded-full overflow-hidden border border-white/10">
                            <div className="h-full bg-white w-[65%] rounded-full shadow-[0_0_10px_rgba(255,255,255,0.5)]" />
                        </div>
                        <span className="text-[10px] font-bold text-white">461 XP</span>
                    </div>
                </div>
            </div>

            {/* Inner Glass Panel for Stats */}
            <div className="bg-gradient-to-br from-[#7AA4FF] to-[#6B95FF] rounded-[2rem] p-1 shadow-inner border border-white/10 grid grid-cols-2 gap-1">
                <div className="rounded-[1.8rem] p-3 flex flex-col items-center justify-center hover:bg-white/5 transition-colors">
                    <span className="text-3xl font-bold text-white tracking-tight drop-shadow-sm">142</span>
                    <span className="text-[10px] text-blue-100 font-bold uppercase tracking-wide mt-1">Zdjęcia</span>
                </div>
                <div className="rounded-[1.8rem] p-3 flex flex-col items-center justify-center hover:bg-white/5 transition-colors relative">
                    <div className="absolute left-0 top-4 bottom-4 w-px bg-white/10" />
                    <span className="text-3xl font-bold text-white tracking-tight drop-shadow-sm">24</span>
                    <span className="text-[10px] text-blue-100 font-bold uppercase tracking-wide mt-1">Znajomi</span>
                </div>
            </div>

        </div>
      </div>
    </div>
  );
};
