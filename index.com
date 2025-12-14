<!DOCTYPE html>
<html lang="zh-TW">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>長者樂活運動大富翁</title>
    
    <!-- React & ReactDOM -->
    <script crossorigin src="https://unpkg.com/react@18/umd/react.production.min.js"></script>
    <script crossorigin src="https://unpkg.com/react-dom@18/umd/react-dom.production.min.js"></script>
    
    <!-- Babel for JSX -->
    <script src="https://unpkg.com/@babel/standalone/babel.min.js"></script>
    
    <!-- Tailwind CSS -->
    <script src="https://cdn.tailwindcss.com"></script>
    
    <!-- Lucide Icons -->
    <script src="https://unpkg.com/lucide@latest"></script>

    <style>
        /* 自定義動畫與樣式修正 */
        @keyframes bounce {
            0%, 100% { transform: translateY(-25%); animation-timing-function: cubic-bezier(0.8,0,1,1); }
            50% { transform: translateY(0); animation-timing-function: cubic-bezier(0,0,0.2,1); }
        }
        .animate-bounce { animation: bounce 1s infinite; }
        
        @keyframes spin { from { transform: rotate(0deg); } to { transform: rotate(360deg); } }
        .animate-spin { animation: spin 1s linear infinite; }

        @keyframes pulse { 0%, 100% { opacity: 1; } 50% { opacity: .5; } }
        .animate-pulse { animation: pulse 2s cubic-bezier(0.4, 0, 0.6, 1) infinite; }

        body { font-family: "Microsoft JhengHei", "Heiti TC", sans-serif; }
    </style>
</head>
<body>
    <div id="root"></div>

    <script type="text/babel">
        const { useState, useEffect, useRef } = React;

        // --- Icon Wrapper Component ---
        // 這是為了在單一 HTML 檔案中正常使用 Lucide Icons
        const LucideIcon = ({ name, size = 24, className = "" }) => {
            const iconRef = useRef(null);
            
            useEffect(() => {
                if (window.lucide) {
                    window.lucide.createIcons({
                        root: iconRef.current ? iconRef.current.parentNode : document,
                        nameAttr: 'data-lucide',
                        attrs: {
                            width: size,
                            height: size,
                            class: className
                        }
                    });
                }
            }, [name, size, className]);

            return <i data-lucide={name} ref={iconRef}></i>;
        };

        // Mapping specific components to Lucide names
        const Dice1 = (p) => <LucideIcon name="dice-1" {...p} />;
        const Dice2 = (p) => <LucideIcon name="dice-2" {...p} />;
        const Dice3 = (p) => <LucideIcon name="dice-3" {...p} />;
        const Dice4 = (p) => <LucideIcon name="dice-4" {...p} />;
        const Dice5 = (p) => <LucideIcon name="dice-5" {...p} />;
        const Dice6 = (p) => <LucideIcon name="dice-6" {...p} />;
        const Trophy = (p) => <LucideIcon name="trophy" {...p} />;
        const Users = (p) => <LucideIcon name="users" {...p} />;
        const Activity = (p) => <LucideIcon name="activity" {...p} />;
        const Brain = (p) => <LucideIcon name="brain" {...p} />;
        const Heart = (p) => <LucideIcon name="heart" {...p} />;
        const ArrowRight = (p) => <LucideIcon name="arrow-right" {...p} />;
        const Play = (p) => <LucideIcon name="play" {...p} />;
        const RefreshCw = (p) => <LucideIcon name="refresh-cw" {...p} />;
        const Star = (p) => <LucideIcon name="star" {...p} />;
        const CheckCircle = (p) => <LucideIcon name="check-circle" {...p} />;
        const XCircle = (p) => <LucideIcon name="x-circle" {...p} />;
        const Sparkles = (p) => <LucideIcon name="sparkles" {...p} />;
        const MessageCircle = (p) => <LucideIcon name="message-circle" {...p} />;
        const Zap = (p) => <LucideIcon name="zap" {...p} />;
        const Shield = (p) => <LucideIcon name="shield" {...p} />;
        const Sword = (p) => <LucideIcon name="sword" {...p} />;
        const ChevronsRight = (p) => <LucideIcon name="chevrons-right" {...p} />;
        const Award = (p) => <LucideIcon name="award" {...p} />;
        const UserMinus = (p) => <LucideIcon name="user-minus" {...p} />;
        const Minimize2 = (p) => <LucideIcon name="minimize-2" {...p} />;
        const Maximize2 = (p) => <LucideIcon name="maximize-2" {...p} />;
        const VideoIcon = (p) => <LucideIcon name="video" {...p} />;


        // --- Gemini API 設定 ---
        const apiKey = ""; // 系統會自動填入 API Key

        async function generateAIContent(prompt) {
          try {
            const response = await fetch(
              `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-09-2025:generateContent?key=${apiKey}`,
              {
                method: 'POST',
                headers: {
                  'Content-Type': 'application/json',
                },
                body: JSON.stringify({
                  contents: [{ parts: [{ text: prompt }] }],
                }),
              }
            );

            if (!response.ok) throw new Error('API request failed');
            const data = await response.json();
            return data.candidates?.[0]?.content?.parts?.[0]?.text || "暫時無法連接 AI 教練。";
          } catch (error) {
            console.error("AI Error:", error);
            return null;
          }
        }

        // --- 卡片資料設定 ---
        const CARDS_DB = [
          { id: 'swap_pos', name: '大風吹', type: 'attack', description: '與指定隊伍交換位置', icon: <RefreshCw /> },
          { id: 'skip_turn', name: '定身術', type: 'attack', description: '指定一隊暫停一回合', icon: <UserMinus /> },
          { id: 'steal_20', name: '吸星大法', type: 'attack', description: '吸取指定隊伍 20 分', icon: <Sword /> },
          { id: 'forward_6', name: '噴射機', type: 'special', description: '直接前進 6 格', icon: <ChevronsRight /> },
          { id: 'double_score', name: '幸運加倍', type: 'special', description: '本回合得分變兩倍', icon: <Zap /> },
        ];

        // --- 遊戲資料設定 ---
        const BOARD_DATA = [
          { id: 0, title: "起點", type: "start", description: "深呼吸三次，準備出發！", points: 0, icon: <Star className="text-yellow-500" /> },
          { id: 1, title: "暖身運動", type: "exercise", description: "大家一起雙手向上舉高 5 次！", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 2, title: "腦筋急轉彎", type: "quiz", description: "請問：什麼水果是紅色的？請講出 3 種。", points: 15, icon: <Brain className="text-purple-500" /> },
          { id: 3, title: "好運機會", type: "chance", description: "骰到好運！直接前進 2 格。", points: 0, effect: "move_2", icon: <Star className="text-orange-500" /> },
          { id: 4, title: "拍手運動", type: "exercise", description: "跟著節奏拍手 10 下！", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 5, title: "社交時光", type: "social", description: "轉頭對右邊的人說：「你今天氣色很好！」", points: 20, icon: <Heart className="text-pink-500" /> },
          { id: 6, title: "肩膀放鬆", type: "exercise", description: "雙肩聳肩放下，重複 5 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 7, title: "休息一下", type: "rest", description: "喝口水，休息一回合。", points: 0, effect: "skip_turn", icon: <RefreshCw className="text-gray-500" /> },
          { id: 8, title: "腿部運動", type: "exercise", description: "坐在椅子上，輪流抬起左右腳膝蓋 10 次。", points: 15, icon: <Activity className="text-blue-500" /> },
          { id: 9, title: "記憶大考驗", type: "quiz", description: "今天是星期幾？現在是早上還是下午？", points: 15, icon: <Brain className="text-purple-500" /> },
          { id: 10, title: "猜拳大賽", type: "social", description: "全組派一人跟老師猜拳，贏的加分！", points: 30, icon: <Users className="text-green-500" /> },
          { id: 11, title: "擴胸運動", type: "exercise", description: "雙手打開做擴胸運動 5 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 12, title: "驚喜獎勵", type: "bonus", description: "大家表現很棒！全組直接加 20 分。", points: 20, icon: <Trophy className="text-yellow-600" /> },
          { id: 13, title: "手指體操", type: "exercise", description: "雙手握拳再張開，重複 10 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 14, title: "大聲說我愛你", type: "social", description: "轉頭對左邊的人大聲說：「我愛你！」", points: 25, icon: <Heart className="text-pink-500" /> },
          { id: 15, title: "小心滑倒", type: "penalty", description: "地板濕滑，退後 1 格。", points: 0, effect: "back_1", icon: <ArrowRight className="text-red-500 rotate-180" /> },
          { id: 16, title: "轉頭運動", type: "exercise", description: "頭慢慢向左轉，再向右轉，重複 3 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 17, title: "數字接龍", type: "quiz", description: "全組一起從 1 數到 10，要大聲喊出來！", points: 15, icon: <Brain className="text-purple-500" /> },
          { id: 18, title: "腳踝運動", type: "exercise", description: "轉動腳踝，左邊 5 圈，右邊 5 圈。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 19, title: "按摩時間", type: "social", description: "幫左邊的朋友搥搥背 10 下。", points: 20, icon: <Heart className="text-pink-500" /> },
          { id: 20, title: "深呼吸", type: "exercise", description: "用鼻子吸氣，嘴巴吐氣，做 5 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 21, title: "顏色辨識", type: "quiz", description: "指出教室裡三樣綠色的東西。", points: 15, icon: <Brain className="text-purple-500" /> },
          { id: 22, title: "大笑瑜珈", type: "exercise", description: "雙手插腰，大聲「哈！哈！哈！」三次。", points: 15, icon: <Activity className="text-blue-500" /> },
          { id: 23, title: "衝刺終點", type: "bonus", description: "再骰一次骰子！", points: 0, effect: "roll_again", icon: <Star className="text-orange-500" /> },
          // --- 新增 20 格 ---
          { id: 24, title: "聳肩運動", type: "exercise", description: "肩膀用力向上聳起，再放鬆，做 10 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 25, title: "眼睛體操", type: "exercise", description: "眼球向上看、向下看、向左看、向右看。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 26, title: "成語接龍", type: "quiz", description: "說出一個有「天」字的成語。", points: 15, icon: <Brain className="text-purple-500" /> },
          { id: 27, title: "大步向前", type: "chance", description: "精神百倍！前進 3 格。", points: 0, effect: "move_3", icon: <Star className="text-orange-500" /> },
          { id: 28, title: "擊掌歡呼", type: "social", description: "跟左右鄰居擊掌，大喊「耶」！", points: 20, icon: <Users className="text-pink-500" /> },
          { id: 29, title: "轉腰運動", type: "exercise", description: "雙手叉腰，慢慢左右轉動腰部 5 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 30, title: "自我肯定", type: "social", description: "大聲說出：「我最棒！我最健康！」", points: 20, icon: <Heart className="text-pink-500" /> },
          { id: 31, title: "喝水時間", type: "rest", description: "補充水分，休息一回合。", points: 0, effect: "skip_turn", icon: <RefreshCw className="text-gray-500" /> },
          { id: 32, title: "抬膝拍手", type: "exercise", description: "抬起膝蓋，雙手在膝蓋下拍手，做 5 次。", points: 15, icon: <Activity className="text-blue-500" /> },
          { id: 33, title: "算術挑戰", type: "quiz", description: "請問：100 減 10 是多少？", points: 15, icon: <Brain className="text-purple-500" /> },
          { id: 34, title: "互相鼓勵", type: "social", description: "對左邊的人說：「你真的很不錯！」", points: 20, icon: <Heart className="text-pink-500" /> },
          { id: 35, title: "手臂畫圈", type: "exercise", description: "雙手向兩側平舉，慢慢畫圓圈 10 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 36, title: "迷路了", type: "penalty", description: "走錯路了，退後 2 格。", points: 0, effect: "back_2", icon: <ArrowRight className="text-red-500 rotate-180" /> },
          { id: 37, title: "抓握練習", type: "exercise", description: "雙手用力握拳，再用力張開，做 10 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 38, title: "水果大會", type: "quiz", description: "請說出 5 種圓形的水果。", points: 15, icon: <Brain className="text-purple-500" /> },
          { id: 39, title: "墊腳尖", type: "exercise", description: "扶著椅背或桌子，踮起腳尖 10 次。", points: 15, icon: <Activity className="text-blue-500" /> },
          { id: 40, title: "超級大獎", type: "bonus", description: "運氣太好了！全組加 30 分。", points: 30, icon: <Trophy className="text-yellow-600" /> },
          { id: 41, title: "脖子伸展", type: "exercise", description: "頭慢慢向後仰，再向前低頭，做 5 次。", points: 10, icon: <Activity className="text-blue-500" /> },
          { id: 42, title: "動物模仿", type: "social", description: "模仿一種動物的叫聲，讓大家猜。", points: 25, icon: <Users className="text-green-500" /> },
          { id: 43, title: "幸運再臨", type: "bonus", description: "獲得再一次擲骰子的機會！", points: 0, effect: "roll_again", icon: <Star className="text-orange-500" /> },
        ];

        const TEAM_COLORS = [
          { bg: 'bg-red-500', text: 'text-red-600', border: 'border-red-500', light: 'bg-red-100', name: '紅隊' },
          { bg: 'bg-blue-500', text: 'text-blue-600', border: 'border-blue-500', light: 'bg-blue-100', name: '藍隊' },
          { bg: 'bg-green-500', text: 'text-green-600', border: 'border-green-500', light: 'bg-green-100', name: '綠隊' },
          { bg: 'bg-yellow-500', text: 'text-yellow-600', border: 'border-yellow-500', light: 'bg-yellow-100', name: '黃隊' },
        ];

        const DiceIcon = ({ value, rolling }) => {
          const icons = [Dice1, Dice2, Dice3, Dice4, Dice5, Dice6];
          const Icon = icons[value - 1] || Dice1;
          return <Icon size={64} className={`text-indigo-600 ${rolling ? 'animate-spin' : ''}`} />;
        };

        const VideoWidget = () => {
            const [isMinimized, setIsMinimized] = useState(false); // 預設展開

            return (
                <div 
                    className={`
                        fixed bottom-0 left-0 md:left-4 z-40 transition-all duration-300 ease-in-out
                        bg-gray-900 rounded-t-xl overflow-hidden border-t-4 border-orange-500 shadow-2xl
                        ${isMinimized ? 'w-56' : 'w-full md:w-80 lg:w-96'}
                    `}
                >
                    <div 
                        onClick={() => setIsMinimized(!isMinimized)}
                        className="flex items-center justify-between p-3 text-white cursor-pointer hover:bg-gray-800 transition-colors"
                    >
                        <div className="flex items-center gap-2 font-bold text-sm md:text-base">
                            <VideoIcon size={18} className="text-orange-400" />
                            <span>{isMinimized ? '播放帶動跳' : '帶動跳影片教學'}</span>
                        </div>
                        <button className="text-gray-400 hover:text-white">
                            {isMinimized ? <Maximize2 size={16} /> : <Minimize2 size={16} />}
                        </button>
                    </div>

                    <div className={`w-full bg-black transition-all duration-300 ${isMinimized ? 'h-0' : 'h-48 md:h-56'}`}>
                        <iframe 
                            width="100%" 
                            height="100%" 
                            src="https://www.youtube.com/embed/JyL9HaIzvis" 
                            title="YouTube video player" 
                            frameBorder="0" 
                            allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" 
                            allowFullScreen
                            className="block"
                        ></iframe>
                    </div>
                </div>
            );
        };

        function ElderlyFitnessMonopoly() {
          const [gameState, setGameState] = useState('setup'); 
          const [teams, setTeams] = useState([]);
          const [currentTeamIndex, setCurrentTeamIndex] = useState(0);
          const [diceValue, setDiceValue] = useState(1);
          const [isRolling, setIsRolling] = useState(false);
          const [currentTask, setCurrentTask] = useState(null);
          const [showWinner, setShowWinner] = useState(false);
          const [turnMultiplier, setTurnMultiplier] = useState(1);
          
          const [selectedCard, setSelectedCard] = useState(null);
          const [newTeamName, setNewTeamName] = useState('');
          const [isComposing, setIsComposing] = useState(false);

          const addTeam = () => {
            if (teams.length >= 4) return;
            const colorIdx = teams.length;
            const name = newTeamName.trim() || TEAM_COLORS[colorIdx].name;
            
            const initialCards = [
                CARDS_DB[0], 
                CARDS_DB[3], 
                CARDS_DB[Math.floor(Math.random() * CARDS_DB.length)]
            ];

            setTeams([...teams, {
              id: Date.now(),
              name: name,
              color: TEAM_COLORS[colorIdx],
              position: 0,
              score: 0,
              skipTurn: false,
              cards: initialCards
            }]);
            setNewTeamName('');
          };

          const removeTeam = (index) => {
            const newTeams = [...teams];
            newTeams.splice(index, 1);
            setTeams(newTeams);
          };

          const startGame = () => {
            if (teams.length < 1) {
              alert("請至少加入一組隊伍！");
              return;
            }
            setGameState('playing');
          };

          const rollDice = () => {
            if (isRolling) return;
            
            const currentTeam = teams[currentTeamIndex];
            if (currentTeam.skipTurn) {
              alert(`${currentTeam.name} 這一回合休息！`);
              const newTeams = [...teams];
              newTeams[currentTeamIndex].skipTurn = false;
              setTeams(newTeams);
              nextTurn();
              return;
            }

            setIsRolling(true);
            let count = 0;
            const interval = setInterval(() => {
              setDiceValue(Math.floor(Math.random() * 6) + 1);
              count++;
              if (count > 10) {
                clearInterval(interval);
                const finalValue = Math.floor(Math.random() * 6) + 1;
                setDiceValue(finalValue);
                setIsRolling(false);
                movePlayer(finalValue);
              }
            }, 100);
          };

          const movePlayer = (steps) => {
            setTimeout(() => {
              const newTeams = [...teams];
              const team = newTeams[currentTeamIndex];
              let newPos = team.position + steps;
              
              if (newPos >= BOARD_DATA.length) {
                newPos = newPos % BOARD_DATA.length;
              }
              if (newPos < 0) newPos = 0;
              
              team.position = newPos;
              setTeams(newTeams);
              
              handleLandOnTile(newPos);
            }, 500);
          };

          const handleLandOnTile = (pos) => {
            const tile = BOARD_DATA[pos];
            setCurrentTask(tile);
            setGameState('task');

            if (tile.effect) {
              setTimeout(() => {
                if (tile.effect === 'move_2') {
                   movePlayer(2); 
                } else if (tile.effect === 'move_3') {
                   movePlayer(3); 
                } else if (tile.effect === 'back_1') {
                   const newTeams = [...teams];
                   let newPos = newTeams[currentTeamIndex].position - 1;
                   if (newPos < 0) newPos = 0;
                   newTeams[currentTeamIndex].position = newPos;
                   setTeams(newTeams);
                   setGameState('playing'); 
                   nextTurn();
                } else if (tile.effect === 'back_2') {
                   const newTeams = [...teams];
                   let newPos = newTeams[currentTeamIndex].position - 2;
                   if (newPos < 0) newPos = 0;
                   newTeams[currentTeamIndex].position = newPos;
                   setTeams(newTeams);
                   setGameState('playing'); 
                   nextTurn();
                } else if (tile.effect === 'skip_turn') {
                   const newTeams = [...teams];
                   newTeams[currentTeamIndex].skipTurn = true;
                   setTeams(newTeams);
                } else if (tile.effect === 'roll_again') {
                    // Wait for user to click OK on modal
                }
              }, 1000);
            }
          };

          const completeTask = (success) => {
            if (success) {
              const newTeams = [...teams];
              newTeams[currentTeamIndex].score += (currentTask.points * turnMultiplier);
              setTeams(newTeams);
            }

            if (currentTask.effect === 'roll_again') {
                setGameState('playing');
                setCurrentTask(null);
                setTurnMultiplier(1);
                return; 
            }

            setGameState('playing');
            setCurrentTask(null);
            nextTurn();
          };

          const nextTurn = () => {
            setTurnMultiplier(1); 
            setCurrentTeamIndex((prev) => (prev + 1) % teams.length);
          };

          const endGame = () => {
            setGameState('finished');
            setShowWinner(true);
          };

          const restartGame = () => {
            setGameState('setup');
            setTeams([]);
            setCurrentTeamIndex(0);
            setShowWinner(false);
          };

          const handleUseCard = (card) => {
              setSelectedCard(card);
              if (card.type === 'attack') {
                  setGameState('select_target');
              } else {
                  if (confirm(`確定要使用【${card.name}】嗎？\n${card.description}`)) {
                      applyCardEffect(card, currentTeamIndex);
                  } else {
                      setSelectedCard(null);
                  }
              }
          };

          const applyCardEffect = (card, targetIdx) => {
              const newTeams = [...teams];
              const targetTeam = newTeams[targetIdx];
              const currentTeam = newTeams[currentTeamIndex];
              let msg = "";

              const cardIndex = currentTeam.cards.findIndex(c => c.id === card.id);
              if (cardIndex > -1) {
                  currentTeam.cards.splice(cardIndex, 1);
              }

              switch(card.id) {
                  case 'swap_pos':
                      const tempPos = currentTeam.position;
                      currentTeam.position = targetTeam.position;
                      targetTeam.position = tempPos;
                      msg = `與【${targetTeam.name}】交換了位置！`;
                      setTimeout(() => handleLandOnTile(currentTeam.position), 500);
                      break;
                  case 'back_3': 
                      targetTeam.position = Math.max(0, targetTeam.position - 3);
                      msg = `【${targetTeam.name}】 被迫退後 3 格！`;
                      break;
                  case 'skip_turn':
                      targetTeam.skipTurn = true;
                      msg = `【${targetTeam.name}】 被暫停一回合！`;
                      break;
                  case 'steal_20':
                      const stolen = Math.min(targetTeam.score, 20);
                      targetTeam.score -= stolen;
                      currentTeam.score += stolen;
                      msg = `從【${targetTeam.name}】 吸取了 ${stolen} 分！`;
                      break;
                  case 'steal_15': 
                      const stolenOld = Math.min(targetTeam.score, 15);
                      targetTeam.score -= stolenOld;
                      currentTeam.score += stolenOld;
                      msg = `從【${targetTeam.name}】 搶走了 ${stolenOld} 分！`;
                      break;
                  case 'forward_6':
                      setTeams(newTeams);
                      setGameState('playing');
                      movePlayer(6);
                      return; 
                  case 'forward_5': 
                      setTeams(newTeams);
                      setGameState('playing');
                      movePlayer(5);
                      return;
                  case 'double_score':
                      setTurnMultiplier(2);
                      msg = `本回合得分將變為兩倍！`;
                      break;
                  default:
                      break;
              }

              setTeams(newTeams);
              if (card.id !== 'swap_pos') {
                  setGameState('playing');
                  setSelectedCard(null);
              } else {
                  setSelectedCard(null); 
              }
              
              if(msg) alert(msg);
          };

          const SetupScreen = () => (
            <div className="flex flex-col items-center justify-center min-h-screen bg-orange-50 p-4">
              <div className="bg-white p-8 rounded-3xl shadow-xl max-w-2xl w-full text-center border-4 border-orange-300">
                <h1 className="text-4xl md:text-5xl font-bold text-orange-600 mb-8 tracking-wider">🏃‍♂️ 長者樂活大富翁 🏃‍♀️</h1>
                
                <div className="mb-8">
                  <h2 className="text-2xl text-gray-700 mb-4 font-bold">第一步：建立分組</h2>
                  <p className="text-gray-500 mb-4">每組開局將獲得 3 張隨機道具卡！</p>
                  <div className="flex gap-2 justify-center mb-4">
                    <input
                      type="text"
                      value={newTeamName}
                      onChange={(e) => setNewTeamName(e.target.value)}
                      onCompositionStart={() => setIsComposing(true)}
                      onCompositionEnd={() => setIsComposing(false)}
                      placeholder="輸入隊名 (例如: 快樂隊)"
                      className="border-2 border-gray-300 rounded-xl px-4 py-3 text-xl w-64 focus:border-orange-500 outline-none"
                      onKeyDown={(e) => {
                        if (e.key === 'Enter' && !isComposing) {
                          addTeam();
                        }
                      }}
                    />
                    <button 
                      onClick={addTeam}
                      disabled={teams.length >= 4}
                      className="bg-green-500 hover:bg-green-600 text-white font-bold py-3 px-6 rounded-xl text-xl disabled:opacity-50 transition"
                    >
                      加入
                    </button>
                  </div>
                  
                  <div className="space-y-3">
                    {teams.map((team, idx) => (
                      <div key={team.id} className={`${team.color.light} p-4 rounded-xl flex justify-between items-center text-xl shadow-sm border-l-8 ${team.color.border}`}>
                        <span className="font-bold flex items-center gap-2">
                          <span className={`w-4 h-4 rounded-full ${team.color.bg}`}></span>
                          {team.name}
                        </span>
                        <button onClick={() => removeTeam(idx)} className="text-red-500 hover:text-red-700 font-bold px-3">
                          刪除
                        </button>
                      </div>
                    ))}
                    {teams.length === 0 && <p className="text-gray-400 text-lg">目前還沒有隊伍，請先加入！</p>}
                  </div>
                </div>

                <button 
                  onClick={startGame}
                  disabled={teams.length === 0}
                  className="w-full bg-orange-500 hover:bg-orange-600 text-white font-bold py-4 rounded-2xl text-3xl shadow-lg transform transition active:scale-95 disabled:opacity-50 disabled:cursor-not-allowed"
                >
                  開始遊戲！
                </button>
              </div>
            </div>
          );

          const TargetSelectionModal = () => (
              <div className="fixed inset-0 bg-black/70 flex items-center justify-center z-50 p-4">
                  <div className="bg-white p-8 rounded-3xl shadow-xl max-w-lg w-full text-center">
                      <h3 className="text-3xl font-bold mb-6 text-gray-800">請選擇【{selectedCard.name}】的攻擊對象</h3>
                      <div className="grid grid-cols-1 gap-4">
                          {teams.map((team, idx) => {
                              if (idx === currentTeamIndex) return null; 
                              return (
                                  <button
                                      key={team.id}
                                      onClick={() => applyCardEffect(selectedCard, idx)}
                                      className={`p-4 rounded-xl border-2 text-xl font-bold flex justify-between items-center hover:bg-gray-100 ${team.color.border} ${team.color.text}`}
                                  >
                                      <span>{team.name}</span>
                                      <span className="text-sm bg-gray-200 px-2 py-1 rounded text-gray-600">目前 {team.score} 分</span>
                                  </button>
                              );
                          })}
                      </div>
                      <button 
                          onClick={() => {
                              setGameState('playing');
                              setSelectedCard(null);
                          }}
                          className="mt-6 text-gray-500 underline text-lg"
                      >
                          取消使用
                      </button>
                  </div>
              </div>
          );

          const TaskModal = () => {
            if (!currentTask) return null;
            const [aiLoading, setAiLoading] = useState(false);
            const [aiTip, setAiTip] = useState(null);
            const [displayTask, setDisplayTask] = useState(currentTask);

            useEffect(() => {
                setDisplayTask(currentTask);
                setAiTip(null);
            }, [currentTask]);

            const handleAISwap = async () => {
                if (aiLoading) return;
                setAiLoading(true);
                const typeMap = {
                    exercise: "適合坐著做的簡單長者運動",
                    quiz: "簡單有趣的長者常識問答",
                    social: "簡單溫馨的長者團體互動遊戲"
                };
                const typeDesc = typeMap[displayTask.type] || "長者互動任務";
                const prompt = `你是長者運動遊戲的主持人。請針對「${typeDesc}」這個類別，產生一個新的、簡單有趣的任務內容。
                要求：
                1. 絕對安全，適合坐姿。
                2. 字數20字以內。
                3. 直接給出任務指令，不要有前言或結語。
                4. 語言：繁體中文。`;

                const newDesc = await generateAIContent(prompt);
                if (newDesc) {
                    setDisplayTask(prev => ({ ...prev, description: newDesc }));
                }
                setAiLoading(false);
            };

            const handleAITip = async () => {
                if (aiLoading) return;
                setAiLoading(true);
                const prompt = `請針對這個長者活動任務：「${displayTask.description}」，用一句話（30字內）說明這對長者有什麼健康好處（例如促進血液循環、預防失智等）。
                語氣：親切、鼓勵。語言：繁體中文。`;
                
                const tip = await generateAIContent(prompt);
                if (tip) {
                    setAiTip(tip);
                }
                setAiLoading(false);
            };

            const isEffectOnly = displayTask.points === 0 && displayTask.effect;
            const canUseAI = ['exercise', 'quiz', 'social'].includes(displayTask.type);

            return (
              <div className="fixed inset-0 bg-black/70 flex items-center justify-center z-50 p-4 animate-in fade-in duration-300">
                <div className="bg-white rounded-3xl shadow-2xl max-w-3xl w-full overflow-hidden transform scale-100 relative">
                  
                  {canUseAI && (
                     <button 
                       onClick={handleAISwap}
                       disabled={aiLoading}
                       className="absolute top-4 right-4 flex items-center gap-2 bg-gradient-to-r from-purple-500 to-pink-500 text-white px-4 py-2 rounded-full font-bold shadow-md hover:scale-105 transition disabled:opacity-50"
                     >
                       <Sparkles size={20} className={aiLoading ? "animate-spin" : ""} />
                       {aiLoading ? "思考中..." : "AI 換一題"}
                     </button>
                  )}

                  <div className={`p-6 ${isEffectOnly ? 'bg-purple-100' : 'bg-blue-100'} text-center mt-8`}>
                    <h2 className="text-3xl font-bold text-gray-800 mb-2">{displayTask.title}</h2>
                    <div className="flex justify-center my-4">
                        {React.cloneElement(displayTask.icon, { size: 80 })}
                    </div>
                  </div>
                  
                  <div className="p-8 text-center space-y-6">
                    <p className="text-4xl text-gray-800 font-bold leading-relaxed min-h-[120px] flex items-center justify-center">
                      {displayTask.description}
                    </p>
                    
                    {canUseAI && (
                        <div className="flex flex-col items-center justify-center gap-2">
                            {!aiTip ? (
                                <button 
                                    onClick={handleAITip}
                                    disabled={aiLoading}
                                    className="text-indigo-600 font-bold underline decoration-dotted hover:text-indigo-800 flex items-center gap-1"
                                >
                                    <MessageCircle size={18} />
                                    AI 教練有話說...
                                </button>
                            ) : (
                                <div className="bg-green-50 border border-green-200 rounded-xl p-4 max-w-lg animate-in slide-in-from-bottom-2">
                                     <p className="text-green-800 font-bold flex items-start gap-2 text-left">
                                        <Sparkles size={20} className="shrink-0 mt-1" />
                                        {aiTip}
                                     </p>
                                </div>
                            )}
                        </div>
                    )}

                    {!isEffectOnly && (
                      <div className="flex flex-col items-center">
                          <p className="text-2xl text-orange-600 font-bold mt-4">
                            任務獎勵：{displayTask.points} 分
                          </p>
                          {turnMultiplier > 1 && (
                              <span className="bg-red-500 text-white text-sm px-2 py-1 rounded-full mt-2 animate-pulse">
                                  加倍卡生效中！得分 x2
                              </span>
                          )}
                      </div>
                    )}

                    <div className="flex justify-center gap-6 mt-8">
                      {isEffectOnly ? (
                         <button 
                         onClick={() => completeTask(true)}
                         className="bg-indigo-500 hover:bg-indigo-600 text-white text-2xl font-bold py-4 px-12 rounded-2xl shadow-lg"
                       >
                         確定
                       </button>
                      ) : (
                        <>
                          <button 
                            onClick={() => completeTask(false)}
                            className="flex items-center gap-2 bg-gray-200 hover:bg-gray-300 text-gray-700 text-2xl font-bold py-4 px-8 rounded-2xl"
                          >
                            <XCircle size={32} />
                            失敗
                          </button>
                          <button 
                            onClick={() => completeTask(true)}
                            className="flex items-center gap-2 bg-green-500 hover:bg-green-600 text-white text-2xl font-bold py-4 px-12 rounded-2xl shadow-lg transform transition hover:scale-105"
                          >
                            <CheckCircle size={32} />
                            成功 (+{displayTask.points * turnMultiplier}分)
                          </button>
                        </>
                      )}
                    </div>
                  </div>
                </div>
              </div>
            );
          };

          const WinnerScreen = () => {
            const sortedTeams = [...teams].sort((a, b) => b.score - a.score);
            const winner = sortedTeams[0];

            return (
              <div className="fixed inset-0 bg-orange-100 z-50 flex flex-col items-center justify-center p-4">
                <div className="bg-white p-10 rounded-3xl shadow-2xl text-center max-w-4xl w-full border-4 border-yellow-400">
                  <Trophy size={100} className="text-yellow-500 mx-auto mb-6 animate-bounce" />
                  <h1 className="text-5xl font-bold text-gray-800 mb-4">遊戲結束！</h1>
                  <h2 className="text-4xl font-bold text-orange-600 mb-8">
                    恭喜 <span className="text-6xl">{winner.name}</span> 獲得冠軍！
                  </h2>
                  
                  <div className="grid grid-cols-1 md:grid-cols-2 gap-4 mb-10">
                    {sortedTeams.map((team, idx) => (
                      <div key={team.id} className={`flex justify-between items-center p-4 rounded-xl text-2xl ${idx === 0 ? 'bg-yellow-100 border-2 border-yellow-400 font-bold' : 'bg-gray-50'}`}>
                        <div className="flex items-center gap-3">
                           <span className="w-8 h-8 rounded-full flex items-center justify-center bg-gray-200 text-gray-600 text-lg font-bold">
                             {idx + 1}
                           </span>
                           <span>{team.name}</span>
                        </div>
                        <span>{team.score} 分</span>
                      </div>
                    ))}
                  </div>

                  <button 
                    onClick={restartGame}
                    className="bg-indigo-500 hover:bg-indigo-600 text-white font-bold py-4 px-10 rounded-2xl text-2xl shadow-lg"
                  >
                    再玩一次
                  </button>
                </div>
              </div>
            );
          };

          if (gameState === 'setup') return <SetupScreen />;
          if (gameState === 'finished') return <WinnerScreen />;

          const currentTeam = teams[currentTeamIndex];

          return (
            <div className="flex flex-col h-screen bg-slate-50 overflow-hidden font-sans">
              <div className="bg-white shadow-md p-4 flex justify-between items-center z-10 shrink-0">
                <div className="flex gap-4 overflow-x-auto pb-1">
                  {teams.map((team, idx) => (
                    <div 
                      key={team.id} 
                      className={`
                        flex flex-col items-center min-w-[100px] p-2 rounded-xl border-2 transition-all
                        ${idx === currentTeamIndex ? 'scale-110 shadow-lg ring-2 ring-offset-2 ring-indigo-300 ' + team.color.bg + ' text-white border-transparent' : 'bg-gray-50 border-gray-200 text-gray-600'}
                      `}
                    >
                      <span className="text-lg font-bold whitespace-nowrap">{team.name}</span>
                      <span className="text-2xl font-black">{team.score}</span>
                      <div className="flex gap-1 mt-1">
                          {team.cards.length > 0 && <span className="text-xs bg-gray-600 text-white px-1 rounded-sm">{team.cards.length}卡</span>}
                          {team.skipTurn && <span className="text-xs bg-red-500 text-white px-1 rounded-sm">休</span>}
                      </div>
                    </div>
                  ))}
                </div>
                
                <button 
                  onClick={endGame}
                  className="ml-4 bg-red-500 hover:bg-red-600 text-white px-4 py-2 rounded-lg font-bold whitespace-nowrap shadow-sm"
                >
                  結束遊戲
                </button>
              </div>

              <div className="flex-1 flex overflow-hidden">
                <div className="flex-1 overflow-y-auto p-4 md:p-8 bg-slate-100">
                   <div className="grid grid-cols-2 md:grid-cols-4 lg:grid-cols-5 gap-3 md:gap-4 auto-rows-fr">
                     {BOARD_DATA.map((tile) => {
                       const teamsOnTile = teams.filter(t => t.position === tile.id);
                       
                       let tileStyles = { bg: 'bg-white', border: 'border-gray-200', text: 'text-gray-800' };
                       switch(tile.type) {
                         case 'start': tileStyles = { bg: 'bg-yellow-100', border: 'border-yellow-400', text: 'text-yellow-800' }; break;
                         case 'exercise': tileStyles = { bg: 'bg-blue-50', border: 'border-blue-200', text: 'text-blue-700' }; break;
                         case 'quiz': tileStyles = { bg: 'bg-purple-50', border: 'border-purple-200', text: 'text-purple-700' }; break;
                         case 'social': tileStyles = { bg: 'bg-pink-50', border: 'border-pink-200', text: 'text-pink-700' }; break;
                         case 'chance': 
                         case 'bonus': tileStyles = { bg: 'bg-orange-50', border: 'border-orange-200', text: 'text-orange-700' }; break;
                         case 'penalty': tileStyles = { bg: 'bg-gray-100', border: 'border-gray-300', text: 'text-red-600' }; break;
                         default: tileStyles = { bg: 'bg-white', border: 'border-gray-200', text: 'text-gray-800' };
                       }

                       return (
                         <div 
                           key={tile.id}
                           className={`
                             relative aspect-square rounded-2xl p-2 flex flex-col items-center justify-between text-center border-2 shadow-sm transition-transform hover:scale-105
                             ${tileStyles.bg} ${tileStyles.border}
                           `}
                         >
                           <span className="text-xs font-bold text-gray-400 absolute top-2 left-2">#{tile.id}</span>
                           <div className="mt-4 transform scale-75 md:scale-100">
                             {tile.icon}
                           </div>
                           <h3 className={`font-bold ${tileStyles.text} text-sm md:text-lg leading-tight`}>{tile.title}</h3>
                           
                           <div className="flex flex-wrap justify-center gap-1 w-full min-h-[24px]">
                             {teamsOnTile.map(t => (
                               <div key={t.id} className={`w-4 h-4 md:w-6 md:h-6 rounded-full border-2 border-white shadow-md ${t.color.bg}`} title={t.name}></div>
                             ))}
                           </div>
                         </div>
                       );
                     })}
                   </div>
                </div>

                <div className="w-80 md:w-96 bg-white border-l border-gray-200 shadow-xl flex flex-col p-6 z-20 shrink-0 overflow-y-auto">
                  <div className="flex-1 flex flex-col items-center justify-start space-y-6 pt-4">
                    
                    <div className="text-center">
                      <h2 className="text-2xl text-gray-500 font-bold mb-2">現在輪到</h2>
                      <div className={`text-4xl font-bold py-2 px-6 rounded-2xl inline-block ${currentTeam.color.light} ${currentTeam.color.text}`}>
                        {currentTeam.name}
                      </div>
                      {turnMultiplier > 1 && <div className="text-red-500 font-bold mt-2 animate-pulse">⚡ 得分加倍中！</div>}
                    </div>

                    <div className="transform scale-150 p-2">
                      <DiceIcon value={diceValue} rolling={isRolling} />
                    </div>

                    <button 
                      onClick={rollDice}
                      disabled={isRolling}
                      className={`
                        w-full py-5 rounded-2xl text-3xl font-bold text-white shadow-lg transition-all transform
                        ${isRolling ? 'bg-gray-400 scale-95 cursor-not-allowed' : 'bg-indigo-600 hover:bg-indigo-700 hover:scale-105 active:scale-95'}
                      `}
                    >
                      {isRolling ? '擲骰子中...' : '擲 骰 子'}
                    </button>
                    
                    <div className="w-full bg-gray-50 p-4 rounded-xl border border-gray-200">
                        <h3 className="text-gray-600 font-bold mb-3 flex items-center gap-2">
                            <Sparkles size={18} /> 我的道具 ({currentTeam.cards.length})
                        </h3>
                        {currentTeam.cards.length === 0 ? (
                            <p className="text-gray-400 text-sm text-center py-4">沒有可用道具</p>
                        ) : (
                            <div className="space-y-2">
                                {currentTeam.cards.map((card, idx) => (
                                    <button
                                        key={idx}
                                        disabled={isRolling}
                                        onClick={() => handleUseCard(card)}
                                        className={`w-full flex items-center gap-3 p-3 rounded-lg border-2 text-left transition hover:brightness-95 disabled:opacity-50
                                            ${card.type === 'attack' ? 'bg-red-50 border-red-200 text-red-700' : 'bg-blue-50 border-blue-200 text-blue-700'}
                                        `}
                                    >
                                        <div className="shrink-0">{card.icon}</div>
                                        <div className="flex-1">
                                            <div className="font-bold text-lg">{card.name}</div>
                                            <div className="text-xs opacity-75">{card.description}</div>
                                        </div>
                                    </button>
                                ))}
                            </div>
                        )}
                    </div>

                  </div>
                </div>

              </div>

              {gameState !== 'setup' && <VideoWidget />}

              {gameState === 'task' && <TaskModal />}
              {gameState === 'select_target' && <TargetSelectionModal />}
            </div>
          );
        }

        const root = ReactDOM.createRoot(document.getElementById('root'));
        root.render(<ElderlyFitnessMonopoly />);
    </script>
</body>
</html>
