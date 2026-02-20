import React, { useState, useEffect } from 'react';
import { Map, Trash2, ChevronUp, Wind, Droplets, ArrowRight, Sun, Cloud, CloudRain, CloudLightning, Moon } from 'lucide-react';
import { AreaChart, Area, ResponsiveContainer, Tooltip, XAxis } from 'recharts';

// --- TYPY I DANE ---

interface HourlyForecast {
  hour: string;
  value: number; // Activity Score (0-100)
  temp: number;
  condition: string; // 'sun', 'cloud', 'rain', 'storm', 'moon'
  windSpeed: number;
  pressure: number;
}

// Przykładowe pełne dane godzinowe dla karty
const MOCK_HOURLY_DATA: HourlyForecast[] = [
  { hour: '12:00', value: 30, temp: 18, condition: 'cloud', windSpeed: 10, pressure: 1012 },
  { hour: '13:00', value: 45, temp: 19, condition: 'sun', windSpeed: 11, pressure: 1013 },
  { hour: '14:00', value: 60, temp: 20, condition: 'sun', windSpeed: 12, pressure: 1013 },
  { hour: '15:00', value: 85, temp: 21, condition: 'sun', windSpeed: 12, pressure: 1014 }, // TERAZ
  { hour: '16:00', value: 90, temp: 20, condition: 'cloud', windSpeed: 14, pressure: 1014 },
  { hour: '17:00', value: 75, temp: 19, condition: 'rain', windSpeed: 18, pressure: 1010 },
  { hour: '18:00', value: 50, temp: 18, condition: 'rain', windSpeed: 16, pressure: 1009 },
  { hour: '19:00', value: 40, temp: 17, condition: 'moon', windSpeed: 10, pressure: 1011 },
  { hour: '20:00', value: 30, temp: 16, condition: 'moon', windSpeed: 8, pressure: 1012 },
];

interface HomeSpotCardProps {
  name: string;
  onClick?: () => void;
}

export const HomeSpotCard = ({ 
  name = "Kanał Żerański", 
  onClick
}: HomeSpotCardProps) => {
  
  // Stan: która godzina jest aktywna (indeks tablicy)
  // Domyślnie ustawiamy np. indeks 3 (godzina 15:00 - "Teraz")
  const [activeIndex, setActiveIndex] = useState(3);
  const activeData = MOCK_HOURLY_DATA[activeIndex];

  // Helper do ikon pogody
  const getWeatherIcon = (condition: string) => {
    switch (condition) {
      case 'sun': return <Sun size={48} className="text-yellow-300 drop-shadow-lg" />;
      case 'cloud': return <Cloud size={48} className="text-blue-100 drop-shadow-lg" />;
      case 'rain': return <CloudRain size={48} className="text-blue-200 drop-shadow-lg" />;
      case 'storm': return <CloudLightning size={48} className="text-purple-200 drop-shadow-lg" />;
      case 'moon': return <Moon size={48} className="text-slate-200 drop-shadow-lg" />;
      default: return <Sun size={48} className="text-yellow-300" />;
    }
  };

  // Helper do tekstu pogody
  const getWeatherLabel = (condition: string) => {
    switch (condition) {
      case 'sun': return 'Słonecznie';
      case 'cloud': return 'Pochmurno';
      case 'rain': return 'Deszczowo';
      case 'storm': return 'Burza';
      case 'moon': return 'Bezchmurna noc';
      default: return 'Pogodnie';
    }
  };

  return (
    <div 
      onClick={onClick}
      className="bg-[#5B8DEF] rounded-[2.5rem] p-6 shadow-xl shadow-blue-900/20 mb-4 cursor-pointer transition-transform active:scale-[0.98] relative overflow-hidden group"
    >
      {/* Tło nagłówka */}
      <div className="absolute top-0 inset-x-0 h-32 bg-gradient-to-b from-white/10 to-transparent pointer-events-none" />

      {/* 1. Header */}
      <div className="flex justify-between items-start mb-6 relative z-10">
          <div>
              <h3 className="text-white text-xl font-bold tracking-tight">{name}</h3>
              <p className="text-blue-100 text-xs font-medium mt-1 opacity-90 flex items-center gap-1">
                 <span className={`w-2 h-2 rounded-full ${activeIndex === 3 ? 'bg-green-400 animate-pulse' : 'bg-white/50'}`} />
                 {activeIndex === 3 ? 'Aktualna godzina' : `Prognoza na ${activeData.hour}`}
              </p>
          </div>
          
          <div className="flex gap-2">
              <button className="w-10 h-10 rounded-xl bg-[#1F2B48] flex items-center justify-center text-white/90 hover:bg-[#151e32] transition-colors shadow-sm">
                  <Trash2 size={18} />
              </button>
              <button className="w-10 h-10 rounded-xl bg-[#1F2B48] flex items-center justify-center text-white/90 hover:bg-[#151e32] transition-colors shadow-sm">
                  <Map size={18} />
              </button>
          </div>
      </div>

      {/* 2. Glass Panel Container */}
      <div className="bg-gradient-to-br from-[#7AA4FF] to-[#6B95FF] rounded-[2rem] p-5 relative overflow-hidden shadow-inner border border-white/10">
          
          <div className="grid grid-cols-[1.2fr_0.8fr] gap-2 relative z-10 mb-4">
              
               {/* Left: Dynamic Weather Data */}
              <div className="flex flex-col justify-between pt-1">
                 <div className="flex items-center gap-3 mb-2">
                    {getWeatherIcon(activeData.condition)}
                    <div>
                        <h2 className="text-4xl font-bold text-white tracking-tighter drop-shadow-sm">{activeData.temp}°</h2>
                    </div>
                 </div>
                 
                 <div>
                    <p className="text-sm font-bold text-white mt-1 mb-3">{getWeatherLabel(activeData.condition)}</p>
                    <div className="flex gap-3 text-white/80">
                        <div className="flex items-center gap-1">
                             <Wind size={14} />
                             <span className="text-xs font-bold">{activeData.windSpeed} km/h</span>
                        </div>
                        <div className="flex items-center gap-1">
                             <Droplets size={14} />
                             <span className="text-xs font-bold">{activeData.pressure} hPa</span>
                        </div>
                    </div>
                 </div>
              </div>

              {/* Right: Circular Activity Gauge (Wykres kołowy) */}
              <div className="flex flex-col items-center justify-center">
                  <div className="relative w-24 h-24 flex items-center justify-center">
                      {/* Tło koła */}
                      <svg className="w-full h-full transform -rotate-90">
                          <circle
                              cx="48"
                              cy="48"
                              r="40"
                              stroke="rgba(255,255,255,0.2)"
                              strokeWidth="8"
                              fill="transparent"
                          />
                          {/* Postęp */}
                          <circle
                              cx="48"
                              cy="48"
                              r="40"
                              stroke="white"
                              strokeWidth="8"
                              fill="transparent"
                              strokeDasharray={251.2}
                              strokeDashoffset={251.2 - (251.2 * activeData.value) / 100}
                              strokeLinecap="round"
                              className="transition-all duration-500 ease-out"
                          />
                      </svg>
                      <div className="absolute inset-0 flex flex-col items-center justify-center">
                          <span className="text-xl font-bold text-white">{activeData.value}%</span>
                          <span className="text-[8px] font-bold text-blue-100 uppercase tracking-wide">Szansa</span>
                      </div>
                  </div>
              </div>
          </div>

          {/* 3. Interactive Area Chart */}
          <div className="relative h-[100px] w-full mt-2">
               <div className="absolute -top-2 right-0">
                  <span className="text-[9px] font-bold text-white/60 uppercase tracking-wider">Przesuń, by sprawdzić</span>
               </div>
               
               <ResponsiveContainer width="100%" height="100%">
                    <AreaChart 
                        data={MOCK_HOURLY_DATA}
                        onMouseMove={(data) => {
                            if (data && data.activeTooltipIndex !== undefined) {
                                setActiveIndex(data.activeTooltipIndex);
                            }
                        }}
                        onMouseLeave={() => {
                            // Opcjonalnie: powrót do "Teraz" po zjechaniu myszką
                            // setActiveIndex(3); 
                        }}
                    >
                        <defs>
                            <linearGradient id="chartInteractive" x1="0" y1="0" x2="0" y2="1">
                                <stop offset="5%" stopColor="#FFFFFF" stopOpacity={0.6}/>
                                <stop offset="95%" stopColor="#FFFFFF" stopOpacity={0}/>
                            </linearGradient>
                        </defs>
                        {/* Ukrywamy domyślny tooltip, bo mamy własny UI */}
                        <Tooltip content={<></>} cursor={{ stroke: 'white', strokeWidth: 1, strokeDasharray: '4 4' }} />
                        
                        <Area 
                            type="monotone" 
                            dataKey="value" 
                            stroke="#FFFFFF" 
                            strokeWidth={3}
                            fill="url(#chartInteractive)" 
                            animationDuration={300}
                        />
                        {/* Wskaźnik wybranego punktu (kropka) */}
                        {/* Niestety Recharts ma ograniczone API do renderowania kropki tylko dla 'active' bez Tooltipa, 
                            ale standardowy cursor załatwia linię. Dodamy kropkę manualnie overlayem w razie potrzeby, 
                            ale tutaj wykres reaguje płynnie. */}
                    </AreaChart>
               </ResponsiveContainer>
               
               {/* Oś czasu pod wykresem */}
               <div className="flex justify-between px-2 mt-1">
                   {MOCK_HOURLY_DATA.map((d, i) => (
                       <span 
                        key={d.hour} 
                        className={`text-[9px] font-bold transition-colors ${i === activeIndex ? 'text-white scale-110' : 'text-white/40'}`}
                       >
                           {i % 2 === 0 ? d.hour : ''}
                       </span>
                   ))}
               </div>
          </div>

      </div>
    </div>
  );
};
