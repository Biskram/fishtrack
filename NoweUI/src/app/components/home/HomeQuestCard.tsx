import React, { useState } from 'react';
import { ChevronDown, ChevronUp, Trophy, CheckCircle2, Circle } from 'lucide-react';

export const HomeQuestCard = () => {
  const [isExpanded, setIsExpanded] = useState(false);

  return (
    <div className="bg-[#5B8DEF] rounded-[2.5rem] p-6 shadow-xl shadow-blue-900/20 relative overflow-hidden transition-all duration-300">
      
      {/* Background Decorative Elements */}
      <div className="absolute -top-24 -right-24 w-64 h-64 bg-white/10 blur-[80px] rounded-full pointer-events-none" />
      <div className="absolute bottom-0 left-0 w-full h-32 bg-gradient-to-t from-[#2A4A8F]/40 to-transparent pointer-events-none" />

      {/* Header: Level Info */}
      <div className="flex justify-between items-start mb-6 relative z-10">
          <div className="flex gap-4">
              <div className="w-14 h-14 bg-gradient-to-b from-yellow-300 to-yellow-600 rounded-2xl flex items-center justify-center shadow-lg text-3xl border-2 border-white/20 transform -rotate-3 shrink-0">
                  <Trophy size={28} className="text-yellow-900" />
              </div>
              <div>
                  <h2 className="text-xl font-bold text-white leading-tight">Cześć, Wędkarz#101</h2>
                  <p className="text-blue-100 text-sm font-medium mt-1">Zdobądź punkty</p>
                  <p className="text-blue-100/80 text-xs mt-1">Wędkarz Nowicjusz • Level 2</p>
              </div>
          </div>
          <div className="px-4 py-1.5 bg-[#2A4A8F]/40 backdrop-blur-md rounded-full text-xs font-bold text-white shadow-inner border border-white/10 h-fit">
              461 XP
          </div>
      </div>

      {/* Progress Bar */}
      <div className="relative z-10 mb-6 px-1">
          <div className="h-3 w-full bg-[#2A4A8F]/30 rounded-full overflow-hidden mb-2 border border-white/5">
              <div className="h-full bg-gradient-to-r from-white/60 via-white to-white w-[65%] rounded-full shadow-[0_0_15px_rgba(255,255,255,0.6)]" />
          </div>
          <div className="flex justify-end">
              <span className="text-xs font-bold text-blue-50">461 / 700</span>
          </div>
      </div>

      {/* Tasks Section Toggle */}
      <div className="relative z-10">
          <button 
            onClick={() => setIsExpanded(!isExpanded)}
            className="flex justify-between items-center w-full px-1 py-2 rounded-xl hover:bg-white/5 transition-colors"
          >
              <h3 className="text-white font-bold text-base">Zadania i punkty</h3>
              {isExpanded ? <ChevronUp className="text-white" /> : <ChevronDown className="text-white" />}
          </button>

          {/* Expanded Content */}
          <div className={`grid transition-all duration-300 ease-out overflow-hidden ${isExpanded ? 'grid-rows-[1fr] opacity-100 mt-4' : 'grid-rows-[0fr] opacity-0'}`}>
              <div className="min-h-0 flex flex-col gap-3">
                  <TaskItem 
                    title="Udostępnij zdjęcie w społeczności" 
                    subtitle="Raz dziennie" 
                    xp={25} 
                  />
                  <TaskItem 
                    title="Uzupełnij na co bierze (3 gatunki)" 
                    subtitle="0/3 dziś" 
                    xp={10} 
                  />
                  <TaskItem 
                    title="Oceń miejscówkę i zgarnij XP" 
                    subtitle="Kanał Żerański" 
                    xp={150} 
                    highlight
                  />
              </div>
          </div>
      </div>
    </div>
  );
};

const TaskItem = ({ title, subtitle, xp, highlight }: { title: string, subtitle: string, xp: number, highlight?: boolean }) => (
    <div className={`flex items-center gap-4 p-4 rounded-2xl border border-white/5 shadow-sm transition-transform active:scale-[0.99] ${highlight ? 'bg-[#426BC2]/60' : 'bg-[#426BC2]/40'}`}>
        <div className="w-6 h-6 rounded-full border-2 border-white/30 flex items-center justify-center shrink-0">
             {/* Empty circle for incomplete task */}
        </div>
        <div className="flex-1 min-w-0">
            <h4 className="text-xs font-bold text-white truncate drop-shadow-sm">{title}</h4>
            <p className="text-[10px] text-blue-100 mt-0.5">{subtitle}</p>
        </div>
        <div className="px-3 py-1.5 rounded-lg bg-[#6B95FF] border border-white/10 text-[10px] font-bold text-white whitespace-nowrap shadow-sm">
            +{xp} XP
        </div>
    </div>
);
