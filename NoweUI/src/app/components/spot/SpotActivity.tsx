import React, { useState } from 'react';
import { 
  Wind, 
  CloudRain, 
  Sun, 
  Moon,
  Thermometer,
  Activity,
  Lock,
  Star,
  Droplet,
  Sunrise,
  Sunset,
  ArrowDown,
  ArrowUp,
  Fish,
  Clock,
  Disc,
  Compass,
  Navigation
} from 'lucide-react';
import { 
  AreaChart, 
  Area, 
  ResponsiveContainer,
  YAxis
} from 'recharts';

// --- HELPERS ---

const getBezierXY = (t: number, sx: number, sy: number, cp1x: number, cp1y: number, ex: number, ey: number) => {
  return {
    x: (1 - t) * (1 - t) * sx + 2 * (1 - t) * t * cp1x + t * t * ex,
    y: (1 - t) * (1 - t) * sy + 2 * (1 - t) * t * cp1y + t * t * ey
  };
};

const getWindDir = (angle: number) => {
    const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return directions[Math.round(angle / 45) % 8];
};

// --- COMPONENTS ---

const TimeAxis = ({ selectedIndex }: { selectedIndex: number }) => {
  const hours = [0, 6, 12, 18, 24];
  
  return (
    <div className="flex justify-between px-1 mt-3 pt-2 border-t border-white/5">
      {hours.map((h) => {
        const isActive = Math.abs(selectedIndex - h) <= 2;
        return (
          <span 
            key={h} 
            className={`text-[9px] font-bold transition-colors duration-300 ${isActive ? 'text-white scale-110' : 'text-slate-600'}`}
          >
            {h < 10 ? `0${h}:00` : `${h}:00`}
          </span>
        );
      })}
    </div>
  );
};

const CursorLine = ({ selectedIndex, heightClass = "bottom-8" }: { selectedIndex: number, heightClass?: string }) => {
  const leftPos = `${(selectedIndex / 24) * 100}%`;
  const timeLabel = `${selectedIndex < 10 ? '0'+selectedIndex : selectedIndex}:00`;

  return (
    <div 
        className={`absolute top-0 ${heightClass} w-[1px] bg-white/50 z-20 pointer-events-none transition-all duration-75 shadow-[0_0_10px_rgba(255,255,255,0.5)]`}
        style={{ left: leftPos }}
    >
        <div className="absolute -top-2 -translate-x-1/2 bg-white text-[#0B1121] text-[9px] font-bold px-1.5 py-0.5 rounded-sm shadow-sm whitespace-nowrap">
            {timeLabel}
        </div>
        <div className="absolute bottom-0 -translate-x-1/2 w-1.5 h-1.5 bg-white rounded-full shadow-sm" />
    </div>
  );
};

// --- DATA & CONFIG ---

const FISH_DATA: Record<string, any> = {
    pike: {
        id: 'pike',
        label: 'Szczupak',
        color: '#10b981', // Emerald
        description: "Szczupak lubi warunki umiarkowane: pochmurne dni z lekkim wiatrem (zwłaszcza zachodnim/południowo-zachodnim).",
        advice: {
            temp: "Optimum to 10-14°C. Przy wyższych temperaturach szukaj go głębiej.",
            wind: "Lubi lekką falę, która maskuje jego obecność.",
            pressure: "Stabilne ~1000hPa to klucz.",
            rain: "Deszcz natlenia wodę i spłukuje pokarm.",
            astro: "Unika ostrego słońca. Najlepszy świt/zmierzch."
        }
    },
    zander: {
        id: 'zander',
        label: 'Sandacz',
        color: '#8b5cf6', // Violet
        description: "Sandacz to drapieżnik 'zmierzchowy'. Uwielbia mętną wodę i słabe oświetlenie.",
        advice: {
            temp: "Lubi ciepło, ale szuka natlenionej wody.",
            wind: "Silniejszy wiatr natlenia wodę - to go pobudza.",
            pressure: "Wymaga absolutnej stabilizacji ciśnienia.",
            rain: "Burze i ulewy latem mogą wywołać szał żerowania.",
            astro: "Nienawidzi światła. Król nocy i pełni."
        }
    },
    carp: {
        id: 'carp',
        label: 'Karp',
        color: '#f59e0b', // Amber
        description: "Karp jest rybą ciepłolubną. Jego metabolizm przyspiesza wraz z temperaturą.",
        advice: {
            temp: "Im cieplej (do 25°C), tym lepiej żeruje.",
            wind: "Ciepły wiatr spychający pokarm do brzegu to pewniak.",
            pressure: "Lubi powolne spadki przed burzą.",
            rain: "Ciepły letni deszcz jest świetny.",
            astro: "Fazy księżyca mają mniejszy wpływ."
        }
    }
};

const generateDayData = () => {
  const data = [];
  const sunrise = 6;
  const sunset = 20;

  for (let i = 0; i <= 24; i++) {
    const hour = i % 24;
    const isDay = hour >= sunrise && hour <= sunset;
    
    // Smooth random walk for temp
    const temp = hour < 6 ? 15 - (6-hour)*0.5 : (hour < 14 ? 15 + (hour-6)*1.5 : 27 - (hour-14)*1.0);
    
    let label = `${hour < 10 ? '0'+hour : hour}:00`;
    if (i === 24) label = '24:00';

    // Celestial Vals
    let sunChartVal = 0;
    if (i >= 6 && i <= 20) {
        sunChartVal = Math.sin(((i - 6) / 14) * Math.PI) * 100; 
    }
    
    // Moon
    let moonChartVal = 0;
    if (i < 6) {
         moonChartVal = Math.cos((i / 6) * (Math.PI/2)) * 80;
    } else if (i > 20) {
         moonChartVal = Math.sin(((i - 20) / 4) * (Math.PI/2)) * 80;
    }

    // Activity
    const generalActivity = Math.round(40 + Math.random() * 40 + (isDay ? 10 : -10));
    
    // Wind
    const windAngle = Math.round(180 + Math.sin(i/5) * 60 + Math.random() * 30); // Mostly South/West
    const windDir = getWindDir(windAngle);
    
    // Fish Specific (Mock)
    const pike = isDay ? Math.round(30 + Math.random() * 50) : 10;
    const zander = !isDay ? Math.round(50 + Math.random() * 40) : 20;
    const carp = Math.round(temp * 2 + 20);

    const influenceBase = 50 + Math.random() * 40;

    data.push({
      index: i,
      hour: hour,
      timeLabel: label,
      temp: Math.round(temp),
      wind: Math.round(10 + Math.sin(i/3) * 5 + Math.random() * 5),
      windAngle,
      windDir,
      humidity: Math.round(60 + Math.cos(i/4) * 20),
      rain: i > 14 && i < 17 ? Math.round(Math.random() * 5) : 0,
      pressure: Math.round(1012 + Math.sin(i/2) * 2),
      
      generalActivity,
      pike,
      zander,
      carp,

      // Influence (0-100)
      influence_temp: Math.min(100, Math.round(influenceBase + (Math.random()*20 - 10))),
      influence_wind: Math.min(100, Math.round(influenceBase + (Math.random()*20 - 10))),
      influence_pressure: Math.min(100, Math.round(influenceBase + (Math.random()*20 - 10))),
      influence_rain: Math.min(100, Math.round(influenceBase + (Math.random()*20 - 10))),
      influence_astro: Math.min(100, Math.round(influenceBase + (Math.random()*20 - 10))),

      sunVal: sunChartVal,
      moonVal: moonChartVal,
      isDay,
      conditionLabel: isDay ? (i > 14 && i < 17 ? 'Deszcz' : 'Słonecznie') : 'Bezchmurnie',
      icon: isDay ? (i > 14 && i < 17 ? CloudRain : Sun) : Moon
    });
  }
  return data;
};

const DATA = generateDayData();
const DAYS = [
    { label: 'Dzisiaj', date: '4 Sie' },
    { label: 'Jutro', date: '5 Sie' },
    { label: 'Środa', date: '6 Sie' },
    { label: 'Czwartek', date: '7 Sie' },
    { label: 'Piątek', date: '8 Sie' },
    { label: 'Sobota', date: '9 Sie' },
    { label: 'Niedziela', date: '10 Sie' },
];

// --- OVERLAY CHART COMPONENT ---

const OverlayChart = ({ 
    data, 
    mainDataKey, 
    mainColor, 
    influenceDataKey, 
    influenceColor, 
    height = 100 
}: any) => (
    <div style={{ width: "100%", height: height }}>
        <ResponsiveContainer width="100%" height="100%">
            <AreaChart data={data} margin={{ top: 5, right: 0, left: 0, bottom: 0 }}>
                <defs>
                    <linearGradient id={`grad-${mainDataKey}`} x1="0" y1="0" x2="0" y2="1">
                        <stop offset="0%" stopColor={mainColor} stopOpacity={0.4} />
                        <stop offset="100%" stopColor={mainColor} stopOpacity={0} />
                    </linearGradient>
                </defs>
                
                <YAxis yAxisId="main" domain={['auto', 'auto']} hide />
                <YAxis yAxisId="influence" domain={[0, 100]} hide />

                {/* Main Metric Layer */}
                {mainDataKey && (
                     <Area 
                        yAxisId="main"
                        type="monotone" 
                        dataKey={mainDataKey} 
                        stroke={mainColor} 
                        strokeWidth={3} 
                        fill={`url(#grad-${mainDataKey})`} 
                        isAnimationActive={false}
                    />
                )}

                {/* Fish Influence Overlay Layer */}
                {influenceDataKey && (
                    <Area 
                        yAxisId="influence"
                        type="monotone" 
                        dataKey={influenceDataKey} 
                        stroke={influenceColor} 
                        strokeWidth={2} 
                        strokeDasharray="4 4"
                        fill="transparent"
                        isAnimationActive={false}
                    />
                )}
            </AreaChart>
        </ResponsiveContainer>
    </div>
);

const MetricCard = ({ 
    title, 
    value, 
    unit, 
    icon: Icon, 
    color, 
    data, 
    dataKey, 
    selectedFishId, 
    isFishUnlocked,
    adviceText, 
    selectedIndex,
    extraContent 
}: any) => {
    const isFishSelected = !!selectedFishId;
    const fishColor = isFishSelected ? FISH_DATA[selectedFishId].color : '#64748b';
    
    // Calculate current influence value
    const currentInfluence = isFishSelected ? data[selectedIndex][`influence_${dataKey}`] : null;

    return (
        <div className="bg-[#1F2B48] rounded-3xl p-5 border border-white/5 shadow-lg relative overflow-hidden group">
            {/* Header */}
            <div className="flex justify-between items-start mb-4 relative z-10">
                <div className="flex items-center gap-3">
                    <div className="p-2.5 rounded-xl bg-black/20 text-white/80 border border-white/5">
                        {Icon && <Icon size={20} style={{ color: color }} />}
                    </div>
                    <div>
                        <h4 className="text-slate-400 text-xs font-bold uppercase tracking-wider">{title}</h4>
                        <div className="flex items-center gap-3">
                            <div className="text-2xl font-bold text-white flex items-baseline gap-1">
                                {value} <span className="text-sm text-slate-500 font-medium">{unit}</span>
                            </div>
                            {extraContent}
                        </div>
                    </div>
                </div>
                
                {/* Specific Influence Badge or Prompt */}
                {isFishSelected ? (
                    isFishUnlocked && (
                        <div className="flex flex-col items-end animate-in fade-in duration-300">
                            <div className="px-2 py-1 rounded-lg border border-white/10 bg-black/20 backdrop-blur-sm flex items-center gap-1.5">
                                <div className="w-1.5 h-1.5 rounded-full" style={{ backgroundColor: fishColor }} />
                                <span className="text-[10px] font-bold text-white">
                                    {currentInfluence}%
                                </span>
                            </div>
                            <span className="text-[9px] text-slate-500 mt-0.5 font-medium uppercase tracking-wide">Wpływ</span>
                        </div>
                    )
                ) : (
                    <div className="flex flex-col items-end">
                         <span className="text-[9px] text-slate-500 font-bold uppercase tracking-wide border border-dashed border-slate-700/50 px-2 py-1 rounded-lg">
                            Wybierz gatunek
                         </span>
                    </div>
                )}
            </div>

            {/* Combined Chart */}
            <div className="relative z-10 h-[100px]">
                 <CursorLine selectedIndex={selectedIndex} heightClass="bottom-0" />
                 <OverlayChart 
                    data={data}
                    mainDataKey={dataKey}
                    mainColor={color}
                    influenceDataKey={(isFishSelected && isFishUnlocked) ? `influence_${dataKey}` : null}
                    influenceColor={fishColor}
                    height={100}
                 />
            </div>
            
            <TimeAxis selectedIndex={selectedIndex} />

            {isFishSelected && isFishUnlocked && (
                <div className="mt-3 pt-3 border-t border-white/5 animate-in fade-in slide-in-from-top-1 duration-300">
                    <p className="text-xs text-slate-300 leading-relaxed font-medium bg-[#0B1121]/50 p-3 rounded-xl border border-white/5">
                        {adviceText}
                    </p>
                </div>
            )}
        </div>
    );
};

const CombinedCelestialCard = ({ data, selectedIndex, selectedFishId, isFishUnlocked, adviceText }: any) => {
    const isFishSelected = !!selectedFishId;
    const fishColor = isFishSelected ? FISH_DATA[selectedFishId].color : '#64748b';
    const currentInfluence = isFishSelected ? data[selectedIndex][`influence_astro`] : null;

    const isSunVisible = selectedIndex >= 6 && selectedIndex <= 20;
    const sunT = Math.max(0, Math.min(1, (selectedIndex - 6) / 14));
    const sunPos = getBezierXY(sunT, 25, 80, 54, -20, 83, 80);

    let moonPos = { x: 0, y: 0 };
    let isMoonVisible = false;

    if (selectedIndex >= 20) {
        isMoonVisible = true;
        const t = (selectedIndex - 20) / 4; 
        moonPos = getBezierXY(t, 83, 80, 92, 50, 100, 40); 
    } else if (selectedIndex <= 6) {
        isMoonVisible = true;
        const t = selectedIndex / 6;
        moonPos = getBezierXY(t, 0, 40, 12, 50, 25, 80); 
    }

    return (
         <div className="bg-[#1F2B48] rounded-3xl p-5 border border-white/5 shadow-lg relative overflow-hidden">
            
            <div className="flex items-center justify-between mb-4 relative z-10">
                <div className="flex items-center gap-3">
                    <div className="p-2.5 rounded-xl bg-black/20 text-white/80 border border-white/5">
                        <Sun size={20} className="text-amber-400" />
                    </div>
                    <div>
                        <h4 className="text-slate-400 text-xs font-bold uppercase tracking-wider">Cykl dobowy</h4>
                        <div className="text-[10px] text-slate-500 font-medium mt-0.5">Wschody, zachody i fazy</div>
                    </div>
                </div>

                {/* Specific Influence Badge or Prompt */}
                {isFishSelected ? (
                    isFishUnlocked && (
                        <div className="flex flex-col items-end animate-in fade-in duration-300">
                            <div className="px-2 py-1 rounded-lg border border-white/10 bg-black/20 backdrop-blur-sm flex items-center gap-1.5">
                                <div className="w-1.5 h-1.5 rounded-full" style={{ backgroundColor: fishColor }} />
                                <span className="text-[10px] font-bold text-white">
                                    {currentInfluence}%
                                </span>
                            </div>
                            <span className="text-[9px] text-slate-500 mt-0.5 font-medium uppercase tracking-wide">Wpływ</span>
                        </div>
                    )
                ) : (
                    <div className="flex flex-col items-end">
                         <span className="text-[9px] text-slate-500 font-bold uppercase tracking-wide border border-dashed border-slate-700/50 px-2 py-1 rounded-lg">
                            Wybierz gatunek
                         </span>
                    </div>
                )}
            </div>

            {/* Info Grid */}
            <div className="grid grid-cols-2 gap-3 mb-4 relative z-10">
                
                {/* SUN COLUMN */}
                <div className="bg-[#0B1121]/50 rounded-xl p-3 border border-white/5 flex flex-col gap-3">
                    <div className="flex justify-between items-start">
                        <div className="flex items-center gap-2 text-amber-400">
                            <Sun size={12} /> <span className="text-[10px] font-bold uppercase">Słońce</span>
                        </div>
                        <div className="text-[9px] font-bold text-slate-400 bg-white/5 px-1.5 py-0.5 rounded flex items-center gap-1">
                             <Clock size={8} /> 14h 23m
                        </div>
                    </div>
                    
                    <div className="flex flex-col gap-2 border-t border-white/5 pt-2">
                         <div className="flex justify-between items-center text-xs text-slate-300">
                            <div className="flex flex-col">
                                <span className="text-[9px] text-slate-500 uppercase font-bold">Świt</span>
                                <span className="font-bold">05:15</span>
                            </div>
                            <div className="flex flex-col items-end">
                                <span className="text-[9px] text-slate-500 uppercase font-bold">Wschód</span>
                                <span className="font-bold text-amber-100">06:00</span>
                            </div>
                         </div>
                         
                         <div className="flex justify-between items-center text-xs text-slate-300">
                            <div className="flex flex-col">
                                <span className="text-[9px] text-slate-500 uppercase font-bold">Zachód</span>
                                <span className="font-bold text-amber-100">20:00</span>
                            </div>
                            <div className="flex flex-col items-end">
                                <span className="text-[9px] text-slate-500 uppercase font-bold">Zmierzch</span>
                                <span className="font-bold">20:45</span>
                            </div>
                         </div>
                    </div>
                </div>

                {/* MOON COLUMN */}
                <div className="bg-[#0B1121]/50 rounded-xl p-3 border border-white/5 flex flex-col gap-3">
                    <div className="flex justify-between items-start">
                        <div className="flex items-center gap-2 text-blue-300">
                            <Moon size={12} /> <span className="text-[10px] font-bold uppercase">Księżyc</span>
                        </div>
                         <div className="text-[9px] font-bold text-slate-400 bg-white/5 px-1.5 py-0.5 rounded flex items-center gap-1">
                             <Clock size={8} /> 09h 37m
                        </div>
                    </div>
                    
                    <div className="flex flex-col gap-2 border-t border-white/5 pt-2">
                         <div className="flex justify-between items-center text-xs text-slate-300">
                            <div className="flex flex-col">
                                <span className="text-[9px] text-slate-500 uppercase font-bold">Oświetlenie</span>
                                <span className="font-bold flex items-center gap-1"><Disc size={10} className="text-blue-400" /> 64%</span>
                            </div>
                            <div className="flex flex-col items-end">
                                <span className="text-[9px] text-slate-500 uppercase font-bold">Wiek</span>
                                <span className="font-bold flex items-center gap-1">18 dni</span>
                            </div>
                         </div>

                         <div className="flex justify-between items-center text-xs text-slate-300">
                            <div className="flex flex-col">
                                <span className="text-[9px] text-slate-500 uppercase font-bold">Wschód</span>
                                <span className="font-bold text-blue-100">20:00</span>
                            </div>
                            <div className="flex flex-col items-end">
                                <span className="text-[9px] text-slate-500 uppercase font-bold">Zachód</span>
                                <span className="font-bold text-blue-100">04:00</span>
                            </div>
                         </div>
                    </div>
                </div>
            </div>

            <div className="h-40 relative w-full mb-2 bg-gradient-to-b from-white/5 to-transparent rounded-xl border border-white/5">
                 <div className="absolute bottom-8 w-full h-[1px] bg-white/10 flex items-center justify-between px-2">
                     <span className="text-[9px] text-slate-600 uppercase">Horyzont</span>
                 </div>
                 
                 <svg viewBox="0 0 100 80" className="w-full h-full overflow-visible absolute top-0 left-0">
                     <path d="M 25 80 Q 54 -20 83 80" fill="none" stroke="#fbbf24" strokeWidth="2" strokeDasharray="4 4" className="opacity-40" />
                     <path d="M 83 80 Q 92 50 100 40" fill="none" stroke="#93c5fd" strokeWidth="2" strokeDasharray="2 2" className="opacity-40" />
                     <path d="M 0 40 Q 12 50 25 80" fill="none" stroke="#93c5fd" strokeWidth="2" strokeDasharray="2 2" className="opacity-40" />

                     {isSunVisible && (
                         <circle cx={sunPos.x} cy={sunPos.y} r={6} fill="#fbbf24" className="transition-all duration-75 ease-linear" style={{ filter: `drop-shadow(0 0 15px #fbbf24)` }} />
                     )}
                     {isMoonVisible && (
                         <g className="transition-all duration-75 ease-linear" style={{ transform: `translate(${moonPos.x}px, ${moonPos.y}px)` }}>
                            <circle r={5} fill="#93c5fd" style={{ filter: `drop-shadow(0 0 10px #93c5fd)` }} />
                            <circle cx={-2} cy={-1} r={1.5} fill="#60a5fa" />
                         </g>
                     )}
                 </svg>

                 {/* Influence Overlay on Celestial Chart */}
                 <div className="absolute inset-0 z-10">
                    <CursorLine selectedIndex={selectedIndex} heightClass="bottom-0" />
                    {(isFishSelected && isFishUnlocked) && (
                        <OverlayChart 
                            data={data}
                            // No main chart data here as visual is SVG
                            influenceDataKey={`influence_astro`}
                            influenceColor={fishColor}
                            height={160}
                        />
                    )}
                 </div>
            </div>

            <TimeAxis selectedIndex={selectedIndex} />

            {isFishSelected && isFishUnlocked && (
                <div className="mt-3 pt-3 border-t border-white/5 animate-in fade-in duration-300">
                     <p className="text-xs text-slate-300 leading-relaxed font-medium bg-[#0B1121]/50 p-3 rounded-xl border border-white/5">
                        {adviceText}
                    </p>
                </div>
            )}
         </div>
    );
};

export const SpotActivity = () => {
  const [selectedIndex, setSelectedIndex] = useState(12);
  const [selectedDay, setSelectedDay] = useState(0);
  const [selectedFishId, setSelectedFishId] = useState<string | null>(null);
  const [isFishUnlocked, setIsFishUnlocked] = useState(false);
  
  const current = DATA[selectedIndex];
  const CurrentIcon = current.icon;
  const currentFishData = selectedFishId ? FISH_DATA[selectedFishId] : null;
  const isFishSelected = !!selectedFishId;

  const handleGlobalInteraction = (e: React.MouseEvent | React.TouchEvent) => {
      const container = e.currentTarget as HTMLDivElement;
      const rect = container.getBoundingClientRect();
      const width = rect.width;
      
      let clientX;
      if ('touches' in e) {
          clientX = e.touches[0].clientX;
      } else {
          if (e.type === 'mousemove' && (e as React.MouseEvent).buttons !== 1) return;
          clientX = (e as React.MouseEvent).clientX;
      }
      const x = clientX - rect.left;
      const percentage = Math.max(0, Math.min(1, x / width));
      setSelectedIndex(Math.round(percentage * 24));
  };

  return (
    <div 
        className="mx-2 mt-4 mb-20 font-sans select-none cursor-crosshair" 
        onTouchMove={handleGlobalInteraction}
        onTouchStart={handleGlobalInteraction}
        onMouseMove={handleGlobalInteraction}
        onMouseDown={handleGlobalInteraction}
        onClick={handleGlobalInteraction}
    >
       
       <div className="flex justify-between items-center mb-6 px-2 mt-4">
         <div>
            <div className="flex items-center gap-2 mb-1">
                <span className={`text-[10px] font-bold px-2 py-0.5 rounded border ${current.isDay ? 'bg-amber-500/10 text-amber-400 border-amber-500/20' : 'bg-blue-500/10 text-blue-400 border-blue-500/20'}`}>
                    {current.timeLabel}
                </span>
                <p className="text-slate-400 text-xs font-medium uppercase tracking-wide">
                    {DAYS[selectedDay].label}, {DAYS[selectedDay].date}
                </p>
            </div>
            <h3 className="text-white text-3xl font-bold tracking-tight flex items-center gap-3">
                {current.temp}° 
                <span className="text-slate-500 font-normal text-base border-l border-white/10 pl-3">
                    {current.conditionLabel}
                </span>
            </h3>
            <div className="flex items-center gap-3 mt-2 text-xs text-blue-200/60 font-medium">
                <span className="flex items-center gap-1"><Droplet size={10} /> {current.humidity}%</span>
                <span className="flex items-center gap-1"><Activity size={10} /> {current.pressure} hPa</span>
            </div>
         </div>
         <div className="bg-[#1F2B48] p-4 rounded-2xl border border-white/5 shadow-lg shadow-black/20">
            {CurrentIcon && <CurrentIcon size={40} className={current.isDay ? "text-amber-400" : "text-blue-300"} />}
         </div>
       </div>

       <div className="flex gap-2 overflow-x-auto pb-4 scrollbar-hide -mx-2 px-2 snap-x mb-6">
           {DAYS.map((day, i) => (
               <button
                key={i}
                onClick={(e) => { e.stopPropagation(); setSelectedDay(i); }} 
                className={`flex-shrink-0 snap-center flex flex-col items-center justify-center w-[60px] h-[64px] rounded-2xl border transition-all duration-200 ${
                    selectedDay === i 
                    ? 'bg-[#1F2B48] border-blue-500/50 shadow-lg shadow-blue-900/20' 
                    : 'bg-white/5 border-transparent hover:bg-white/10 opacity-60'
                }`}
               >
                   <span className={`text-[10px] font-bold uppercase mb-1 ${selectedDay === i ? 'text-blue-400' : 'text-slate-500'}`}>
                       {day.label.slice(0, 3)}
                   </span>
                   <span className={`text-sm font-bold ${selectedDay === i ? 'text-white' : 'text-slate-300'}`}>
                       {day.date.split(' ')[0]}
                   </span>
               </button>
           ))}
       </div>

       <div className="mb-6 px-1">
           <label className="text-[10px] font-bold text-slate-500 uppercase tracking-wider mb-2 block">Wybierz gatunek</label>
           <div className="flex gap-2">
               {Object.values(FISH_DATA).map((fish: any) => (
                   <button
                    key={fish.id}
                    onClick={(e) => {
                        e.stopPropagation();
                        if (selectedFishId === fish.id) {
                            setSelectedFishId(null);
                            setIsFishUnlocked(false);
                        } else {
                            setSelectedFishId(fish.id);
                            setIsFishUnlocked(false); 
                        }
                    }}
                    className={`flex-1 py-3 rounded-xl border text-xs font-bold transition-all flex flex-col items-center gap-1 ${
                        selectedFishId === fish.id
                        ? 'bg-[#1F2B48] text-white shadow-lg'
                        : 'bg-transparent border-white/10 text-slate-400 hover:bg-white/5'
                    }`}
                    style={{ borderColor: selectedFishId === fish.id ? fish.color : '' }}
                   >
                       <span style={{ color: selectedFishId === fish.id ? fish.color : 'inherit' }}>{fish.label}</span>
                   </button>
               ))}
           </div>
       </div>

       {/* ACTIVITY CHART */}
       <div className="relative mb-8 bg-[#1F2B48] rounded-[2rem] p-5 shadow-xl border border-white/5 overflow-hidden">
            {selectedFishId && (
                 <div 
                    className="absolute top-0 right-0 w-full h-full opacity-20 blur-[80px] transition-colors duration-700 pointer-events-none"
                    style={{ backgroundColor: currentFishData.color }}
                 />
            )}

            <div className="flex justify-between items-center mb-4 relative z-10">
                <h3 className="text-white font-bold flex items-center gap-2">
                    <Activity size={18} className="text-green-400" />
                    Aktywność brań
                </h3>
                
                <div className="flex items-center gap-2">
                    {/* General Activity Badge */}
                    <div className="px-3 py-1 bg-black/20 rounded-full text-xs font-bold text-green-400 border border-white/5">
                        {current.generalActivity}%
                    </div>

                    {/* Specific Fish Badge */}
                    {isFishSelected ? (
                         isFishUnlocked && (
                            <div className="px-3 py-1 bg-black/20 rounded-full text-xs font-bold border border-white/5 flex items-center gap-1.5 animate-in fade-in duration-300" style={{ color: currentFishData.color }}>
                                <Fish size={10} />
                                {current[selectedFishId]}%
                            </div>
                         )
                    ) : (
                         <span className="text-[9px] text-slate-500 font-bold uppercase tracking-wide border border-dashed border-slate-700/50 px-2 py-1 rounded-lg">
                            Wybierz gatunek
                         </span>
                    )}
                </div>
            </div>

            <div className="relative h-[160px] w-full mb-2">
                <CursorLine selectedIndex={selectedIndex} heightClass="bottom-0" />
                 <div className="absolute inset-0">
                     <OverlayChart 
                        data={DATA}
                        mainDataKey="generalActivity"
                        mainColor="#22c55e"
                        influenceDataKey={selectedFishId && isFishUnlocked ? selectedFishId : null}
                        influenceColor={currentFishData?.color}
                        height={160}
                     />
                </div>

                {selectedFishId && !isFishUnlocked && (
                    <div className="absolute inset-0 flex items-center justify-center z-30 bg-black/40 backdrop-blur-[2px] transition-all rounded-xl">
                        <button 
                            onClick={(e) => { e.stopPropagation(); setIsFishUnlocked(true); }}
                            className="bg-black/60 backdrop-blur-md border border-white/20 text-white px-5 py-2.5 rounded-xl font-bold text-xs flex items-center gap-2 shadow-xl hover:scale-105 transition-transform"
                        >
                            <Lock size={14} className="text-yellow-400" />
                            Odblokuj dla: {currentFishData.label}
                        </button>
                    </div>
                )}
            </div>
            
            <TimeAxis selectedIndex={selectedIndex} />
       </div>

       {/* STRATEGY */}
       {selectedFishId && isFishUnlocked && (
           <div className="mb-8 animate-in fade-in slide-in-from-bottom-4 duration-500">
               <div className="bg-gradient-to-br from-[#1F2B48] to-[#0B1121] p-5 rounded-[2rem] border border-white/10 shadow-lg relative overflow-hidden">
                   <div className="absolute top-0 right-0 w-32 h-32 bg-white/5 blur-[50px] rounded-full" />
                   <h3 className="text-white font-bold text-lg mb-2 flex items-center gap-2 relative z-10">
                       <Star size={18} style={{ color: currentFishData.color }} />
                       Strategia: {currentFishData.label}
                   </h3>
                   <p className="text-sm text-slate-300 leading-relaxed relative z-10">
                       {currentFishData.description}
                   </p>
               </div>
           </div>
       )}

       {/* METRICS */}
       <div className="flex flex-col gap-4">
           
           <MetricCard 
                title="Temperatura" 
                value={current.temp} 
                unit="°C" 
                icon={Thermometer} 
                color="#fbbf24" 
                data={DATA} 
                dataKey="temp"
                selectedFishId={selectedFishId}
                isFishUnlocked={isFishUnlocked}
                adviceText={currentFishData?.advice.temp}
                selectedIndex={selectedIndex}
           />

            <MetricCard 
                title="Wiatr" 
                value={current.wind} 
                unit="km/h" 
                icon={Wind} 
                color="#94a3b8" 
                data={DATA} 
                dataKey="wind"
                selectedFishId={selectedFishId}
                isFishUnlocked={isFishUnlocked}
                adviceText={currentFishData?.advice.wind}
                selectedIndex={selectedIndex}
                extraContent={
                    <div className="flex items-center gap-1.5 px-2 py-0.5 bg-black/20 rounded-md border border-white/5 ml-1">
                        <Navigation 
                            size={12} 
                            className="text-slate-400 transition-transform duration-300" 
                            style={{ transform: `rotate(${current.windAngle}deg)` }}
                        />
                        <span className="text-[10px] font-bold text-slate-300">{current.windDir}</span>
                    </div>
                }
           />

            <MetricCard 
                title="Opady" 
                value={current.rain} 
                unit="mm" 
                icon={CloudRain} 
                color="#3b82f6" 
                data={DATA} 
                dataKey="rain"
                selectedFishId={selectedFishId}
                isFishUnlocked={isFishUnlocked}
                adviceText={currentFishData?.advice.rain}
                selectedIndex={selectedIndex}
           />
           
           <MetricCard 
                title="Ciśnienie" 
                value={current.pressure} 
                unit="hPa" 
                icon={Activity} 
                color="#10b981" 
                data={DATA} 
                dataKey="pressure"
                selectedFishId={selectedFishId}
                isFishUnlocked={isFishUnlocked}
                adviceText={currentFishData?.advice.pressure}
                selectedIndex={selectedIndex}
           />

           <CombinedCelestialCard 
                data={DATA} 
                selectedIndex={selectedIndex} 
                selectedFishId={selectedFishId} 
                isFishUnlocked={isFishUnlocked}
                adviceText={currentFishData?.advice.astro}
           />

       </div>
    </div>
  );
};
