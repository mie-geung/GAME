// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'GAME';

  @override
  String continueSemantics(String game) {
    return '$game 이어 하기';
  }

  @override
  String get recordsSection => '기록';

  @override
  String get settingsSection => '설정';

  @override
  String get settingsTitle => '기록과 설정';

  @override
  String get sound => '효과음';

  @override
  String get music => '음악';

  @override
  String get soundCredits =>
      '음악 Joth, The Cynic Project, yd, Wolfgang_ · 효과음 Kenney';

  @override
  String get haptics => '진동';

  @override
  String get clearRecords => '기록 지우기';

  @override
  String get clearRecordsConfirmTitle => '기록을 지울까요?';

  @override
  String get clearRecordsConfirmBody => '모든 게임의 기록이 지워져요. 하던 게임은 남아요.';

  @override
  String get clearRecordsConfirmAction => '지우기';

  @override
  String get cancel => '취소';

  @override
  String get privacyNote => '광고, 가입, 데이터 수집이 없어요. 모든 기록은 이 휴대폰에만 있어요.';

  @override
  String versionLine(String version) {
    return 'GAME $version · MIE';
  }

  @override
  String get homeEmpty => '게임을 준비하고 있어요.';

  @override
  String get homeStart => 'START';

  @override
  String get homeResume => '이어서 해요';

  @override
  String homeStartSemantics(String game) {
    return '$game 시작';
  }

  @override
  String homePageSemantics(int index, int total) {
    return '$total개 중 $index번째 게임';
  }

  @override
  String get homeNextGame => '다음 게임';

  @override
  String get homePrevGame => '이전 게임';

  @override
  String get back => '뒤로';

  @override
  String get rules => '규칙 보기';

  @override
  String get pause => '멈춤';

  @override
  String rulesTitle(String game) {
    return '$game 규칙';
  }

  @override
  String get rulesOk => '알겠어요';

  @override
  String get pausedTitle => '잠시 멈췄어요';

  @override
  String get pausedBody => '지금 상태는 자동으로 저장돼요. 나중에 이어서 할 수 있어요.';

  @override
  String get resume => '계속하기';

  @override
  String get newGame => '새 게임';

  @override
  String get backToHome => '처음으로';

  @override
  String get chooseDifficulty => '난이도를 골라요';

  @override
  String get start => '시작하기';

  @override
  String get difficultyEasy => '쉬움';

  @override
  String get difficultyNormal => '보통';

  @override
  String get difficultyHard => '어려움';

  @override
  String get newBest => '최고 기록';

  @override
  String get noRecord => '—';

  @override
  String get resultSolved => '다 풀었어요';

  @override
  String get resultWon => '이겼어요';

  @override
  String get resultLost => '졌어요';

  @override
  String get resultDraw => '비겼어요';

  @override
  String get resultGameOver => '게임이 끝났어요';

  @override
  String progressCellsLeft(int count) {
    return '$count칸 남음';
  }

  @override
  String progressScore(String score) {
    return '$score점';
  }

  @override
  String progressMinesLeft(int count) {
    return '지뢰 $count개 남음';
  }

  @override
  String progressCardsLeft(int count) {
    return '남은 카드 $count장';
  }

  @override
  String progressMoves(int count) {
    return '$count수';
  }

  @override
  String summaryBest(String value) {
    return '최고 $value';
  }

  @override
  String summaryWins(String count) {
    return '이긴 판 $count';
  }

  @override
  String recordBestScore(String value) {
    return '최고 점수 $value';
  }

  @override
  String recordBestScoreTile(String score, String tile) {
    return '최고 점수 $score · 가장 큰 수 $tile';
  }

  @override
  String recordLevelTime(String level, String time) {
    return '$level $time';
  }

  @override
  String recordWinsFastest(String wins, String time) {
    return '$wins판 이김 · 가장 빠른 $time';
  }

  @override
  String recordWinsLosses(String wins, String losses) {
    return '$wins판 이김 · $losses판 짐';
  }

  @override
  String get sudokuName => '스도쿠';

  @override
  String get sudokuTagline => '숫자 1~9로 칸을 채워요';

  @override
  String get sudokuRule1 => '가로줄, 세로줄, 굵은 3×3 칸 안에 1~9가 한 번씩만 들어가요.';

  @override
  String get sudokuRule2 => '칸을 누르고 아래 숫자를 고르면 채워져요.';

  @override
  String get sudokuRule3 => '메모를 켜면 작은 숫자로 후보를 적어 둘 수 있어요.';

  @override
  String get sudokuHintEasy => '빈칸이 적어요';

  @override
  String get sudokuHintNormal => '적당히 생각해야 해요';

  @override
  String get sudokuHintHard => '오래 생각해야 해요';

  @override
  String get blocksName => '블록 내리기';

  @override
  String get blocksTagline => '떨어지는 블록으로 줄을 채워요';

  @override
  String get blocksRule1 => '블록이 위에서 떨어져요. 옮기고 돌려서 가로줄을 채워요.';

  @override
  String get blocksRule2 => '가로줄이 가득 차면 사라지고 점수를 얻어요.';

  @override
  String get blocksRule3 => '블록이 맨 위까지 쌓이면 끝나요.';

  @override
  String get minesName => '지뢰 찾기';

  @override
  String get minesTagline => '숫자를 보고 지뢰를 피해요';

  @override
  String get minesRule1 => '칸을 누르면 열려요. 숫자는 둘레 8칸에 있는 지뢰 수예요.';

  @override
  String get minesRule2 => '지뢰 같은 칸은 길게 눌러 깃발을 꽂아요.';

  @override
  String get minesRule3 => '지뢰가 아닌 칸을 모두 열면 이겨요.';

  @override
  String get minesHintEasy => '9×9, 지뢰 10개';

  @override
  String get minesHintNormal => '12×12, 지뢰 24개';

  @override
  String get minesHintHard => '14×14, 지뢰 36개';

  @override
  String get mergeName => '숫자 합치기';

  @override
  String get mergeTagline => '같은 숫자를 밀어서 합쳐요';

  @override
  String get mergeRule1 => '밀면 모든 타일이 그쪽으로 움직여요.';

  @override
  String get mergeRule2 => '같은 숫자 두 개가 만나면 하나로 합쳐져요.';

  @override
  String get mergeRule3 => '더 움직일 수 없으면 끝나요.';

  @override
  String get solitaireName => '솔리테어';

  @override
  String get solitaireTagline => '카드를 무늬별로 모아요';

  @override
  String get solitaireRule1 => '위 네 칸에 무늬별로 A부터 K까지 쌓아요.';

  @override
  String get solitaireRule2 => '아래 열에는 빨강과 검정을 번갈아 한 단계 낮은 카드를 놓아요.';

  @override
  String get solitaireRule3 => '카드를 누르면 갈 수 있는 곳으로 옮겨져요.';

  @override
  String get omokName => '오목';

  @override
  String get omokTagline => '컴퓨터와 다섯 줄 만들기';

  @override
  String get omokRule1 => '나는 흑돌이고 먼저 둬요.';

  @override
  String get omokRule2 => '가로, 세로, 대각선으로 돌 다섯 개를 이으면 이겨요.';

  @override
  String get omokRule3 => '컴퓨터가 다섯 개를 만들기 전에 막아요.';

  @override
  String get omokHintEasy => '컴퓨터가 실수를 해요';

  @override
  String get omokHintNormal => '한 수 앞을 봐요';

  @override
  String get omokHintHard => '두 수 앞을 봐요';

  @override
  String get sudokuHint => '칸을 누르고 숫자를 골라요';

  @override
  String get toolUndo => '되돌리기';

  @override
  String get toolErase => '지우기';

  @override
  String get toolNotesOff => '메모 켜기';

  @override
  String get toolNotesOn => '메모 켜짐';

  @override
  String get sudokuBoard => '스도쿠 판';

  @override
  String sudokuCellLabel(int row, int col, String content) {
    return '$row행 $col열, $content';
  }

  @override
  String sudokuCellGiven(int digit) {
    return '$digit, 처음 숫자';
  }

  @override
  String sudokuCellWrong(int digit) {
    return '$digit, 틀림';
  }

  @override
  String get sudokuCellEmpty => '빈칸';

  @override
  String sudokuCellNotes(String notes) {
    return '빈칸, 메모 $notes';
  }

  @override
  String sudokuEnterDigit(int digit) {
    return '$digit 넣기';
  }

  @override
  String sudokuNoteDigit(int digit) {
    return '메모 $digit';
  }

  @override
  String get blocksNext => '다음';

  @override
  String get blocksScore => '점수';

  @override
  String get blocksLines => '줄';

  @override
  String get blocksLevel => '단계';

  @override
  String get blocksLeft => '왼쪽';

  @override
  String get blocksRotate => '돌리기';

  @override
  String get blocksRight => '오른쪽';

  @override
  String get blocksSoftDrop => '내리기';

  @override
  String get blocksHardDrop => '떨어뜨리기';

  @override
  String get blocksHint => '판을 밀거나 눌러도 움직여요';

  @override
  String get blocksBoard => '블록 판';

  @override
  String blocksResultDetail(String best, String lines) {
    return '최고 점수 $best · 줄 $lines';
  }

  @override
  String get playAgain => '다시 하기';

  @override
  String minesLeftInfo(int count) {
    return '남은 지뢰 $count';
  }

  @override
  String get minesModeOpen => '열기';

  @override
  String get minesModeFlag => '깃발';

  @override
  String get minesHint => '길게 누르면 깃발을 꽂아요. 첫 칸은 언제나 안전해요.';

  @override
  String get minesHintFlag => '누르면 깃발, 길게 누르면 열어요.';

  @override
  String get minesBoard => '지뢰 판';

  @override
  String minesCellLabel(int row, int col, String content) {
    return '$row행 $col열, $content';
  }

  @override
  String get minesCellClosed => '닫힌 칸';

  @override
  String get minesCellFlagged => '깃발';

  @override
  String get minesCellEmpty => '빈칸';

  @override
  String minesCellNumber(int count) {
    return '숫자 $count';
  }

  @override
  String get minesCellMine => '지뢰';

  @override
  String get minesCellExploded => '밟은 지뢰';

  @override
  String get minesCellWrongFlag => '잘못 꽂은 깃발';

  @override
  String get mergeScore => '점수';

  @override
  String get mergeBest => '최고';

  @override
  String get mergeHint => '밀어서 같은 숫자를 합쳐요';

  @override
  String get mergeBoard => '숫자 판';

  @override
  String get mergeEmpty => '빈칸';

  @override
  String mergeRowValue(int row, String cells) {
    return '$row줄: $cells';
  }

  @override
  String get mergeSlideLeft => '왼쪽으로 밀기';

  @override
  String get mergeSlideRight => '오른쪽으로 밀기';

  @override
  String get mergeSlideUp => '위로 밀기';

  @override
  String get mergeSlideDown => '아래로 밀기';

  @override
  String get mergeTargetTitle => '목표 숫자를 만들었어요';

  @override
  String get mergeTargetDetail => '계속해서 더 큰 수를 만들어 봐요';

  @override
  String get mergeEndHere => '여기서 끝내기';

  @override
  String mergeResultDetail(String best, String tile) {
    return '최고 점수 $best · 가장 큰 수 $tile';
  }

  @override
  String solitaireMoves(int count) {
    return '이동 $count';
  }

  @override
  String get solitaireHint => '카드를 누르면 갈 수 있는 곳으로 옮겨요';

  @override
  String get solitaireAutoFinish => '자동 정리';

  @override
  String get solitaireBoard => '카드 판';

  @override
  String solitaireStock(int count) {
    return '덱, $count장';
  }

  @override
  String get solitaireRecycle => '덱 다시 뒤집기';

  @override
  String get solitaireWaste => '넘긴 카드';

  @override
  String solitaireFoundation(String suit, String card) {
    return '$suit 모으는 곳, $card';
  }

  @override
  String solitaireFoundationEmpty(String suit) {
    return '$suit 모으는 곳, 비어 있음';
  }

  @override
  String solitaireColumnEmpty(int col) {
    return '$col열, 비어 있음';
  }

  @override
  String get solitaireFaceDown => '뒷면 카드';

  @override
  String solitaireCard(String rank, String suit) {
    return '$suit $rank';
  }

  @override
  String get suitHeart => '하트';

  @override
  String get suitSpade => '스페이드';

  @override
  String get suitDiamond => '다이아몬드';

  @override
  String get suitClub => '클로버';

  @override
  String get rankAce => '에이스';

  @override
  String get rankJack => '잭';

  @override
  String get rankQueen => '퀸';

  @override
  String get rankKing => '킹';

  @override
  String solitaireResultDetail(String moves, String best) {
    return '이동 $moves · 가장 빠른 $best';
  }

  @override
  String get omokMe => '나';

  @override
  String omokComputer(String level) {
    return '컴퓨터 · $level';
  }

  @override
  String get omokYourTurn => '내 차례';

  @override
  String get omokThinking => '생각 중';

  @override
  String get omokHint => '다섯 개를 먼저 한 줄로 이으면 이겨요';

  @override
  String get omokHintConfirm => '한 번 더 누르면 돌을 놓아요';

  @override
  String get omokBoard => '오목 판';

  @override
  String omokPointLabel(int row, int col, String content) {
    return '$row행 $col열, $content';
  }

  @override
  String get omokPointEmpty => '빈칸';

  @override
  String get omokPointBlack => '흑돌';

  @override
  String get omokPointWhite => '백돌';

  @override
  String omokPointLast(String content) {
    return '$content, 마지막 수';
  }

  @override
  String get finaleName => 'Unknown';

  @override
  String get finaleTagline => '문을 지날 때마다 다른 게임이 돼요';

  @override
  String get finaleRule1 => '빛나는 문을 지나면 다른 게임이 시작돼요. 나오는 순서는 바퀴마다 섞여요.';

  @override
  String get finaleRule2 =>
      '문 일곱 개와 마지막 판을 지나면 한 바퀴예요. 모두 다섯 바퀴이고, 바퀴마다 새 규칙이 생겨요.';

  @override
  String get finaleRule3 => '잡히면 그 스테이지부터 다시 해요. 처음 5초는 연습이라 잡히지 않아요.';

  @override
  String finaleReached(int lap, int stage) {
    return '$lap바퀴, 스테이지 $stage까지 갔어요';
  }

  @override
  String finaleReachedLast(int lap) {
    return '$lap바퀴, 마지막 판까지 갔어요';
  }

  @override
  String finaleFarthest(int lap, int stage) {
    return '가장 멀리 간 곳: $lap바퀴, 스테이지 $stage';
  }

  @override
  String finaleFarthestLast(int lap) {
    return '가장 멀리 간 곳: $lap바퀴, 마지막 판';
  }

  @override
  String finaleLapTime(int lap, String time) {
    return '$lap바퀴 $time';
  }

  @override
  String progressStage(int lap, int stage) {
    return '$lap바퀴, 스테이지 $stage';
  }

  @override
  String progressStageLast(int lap) {
    return '$lap바퀴, 마지막 판';
  }

  @override
  String get finaleBlocks => '블록';

  @override
  String get finaleSudoku => '스도쿠';

  @override
  String get finaleMines => '지뢰 찾기';

  @override
  String get finaleMerge => '숫자 합치기';

  @override
  String get finaleCards => '솔리테어';

  @override
  String get finaleOmok => '오목';

  @override
  String get finalePlane => '비행기';

  @override
  String get finaleLast => '마지막 판';

  @override
  String get finaleBlocksGuide => '화면 왼쪽과 오른쪽을 눌러 움직여요';

  @override
  String get finaleSudokuGuide => '밀어서 달아나요. 지나온 길이 어둠에 메워져요';

  @override
  String get finaleMinesGuide => '밀어서 훑고, 안전한 칸을 눌러 걸어요. 뒤에서 터져요';

  @override
  String get finaleMergeGuide => '밀어서 도망가요. 같은 숫자는 합치고, 큰 숫자는 피해요';

  @override
  String get finaleCardsGuide => '빨강과 검정을 번갈아 밟아요. 왼쪽이나 오른쪽을 눌러요';

  @override
  String get finaleOmokGuide => '당겼다 놓아 부딪혀요. 밀려나 떨어지면 끝나요';

  @override
  String get finalePlaneGuide => '밀면 기울어요. 총알을 피해 빛나는 문까지 날아요';

  @override
  String get finaleLastGuide => '바닥을 눌러 걸어요. 빛이 드는 빈칸 아래로 피해요';

  @override
  String get finaleBlocksLap2 => '새 규칙: 블록이 옆에서도 날아와요';

  @override
  String get finaleBlocksLap3 => '새 규칙: 화면 왼쪽과 오른쪽이 이어져요';

  @override
  String get finaleBlocksLap4 => '새 규칙: 판이 커져요. 문은 더 멀리, 더 높이 있어요';

  @override
  String get finaleBlocksLap5 => '새 규칙: 가장 큰 판이에요. 블록이 더 많이 떨어져요';

  @override
  String get finaleSudokuLap2 => '새 규칙: 벽이 움직여 길이 바뀌어요';

  @override
  String get finaleSudokuLap3 => '새 규칙: 내 둘레만 보여요';

  @override
  String get finaleSudokuLap4 => '새 규칙: 미로가 화면보다 커져요';

  @override
  String get finaleSudokuLap5 => '새 규칙: 가장 큰 미로에서 내 둘레만 보여요';

  @override
  String get finaleMinesLap2 => '새 규칙: 18칸, 안개가 끼어요';

  @override
  String get finaleMinesLap3 => '새 규칙: 24칸, 지뢰가 걸어 다녀요';

  @override
  String get finaleMinesLap4 => '새 규칙: 28칸, 길이 일곱 줄로 넓어져요';

  @override
  String get finaleMinesLap5 => '새 규칙: 32칸, 확인한 칸을 곧 잊어요';

  @override
  String get finaleMergeLap2 => '새 규칙: 128을 만들어요. 큰 숫자끼리도 합쳐요';

  @override
  String get finaleMergeLap3 => '새 규칙: 256을 만들어요. 반으로 줄이는 칸이 있어요';

  @override
  String get finaleMergeLap4 => '새 규칙: 512를 만들어요. 반으로 줄이는 칸이 움직여요';

  @override
  String get finaleMergeLap5 => '새 규칙: 1024를 만들어요. 문이 옮겨 다녀요';

  @override
  String get finaleCardsLap2 => '새 규칙: 숫자도 하나씩 작아져야 해요';

  @override
  String get finaleCardsLap3 => '새 규칙: 위아래 둘이 함께 움직여요';

  @override
  String get finaleCardsLap4 => '새 규칙: 화살표가 위면 하나씩 커져야 해요';

  @override
  String get finaleCardsLap5 => '새 규칙: 위아래 둘이 화살표를 따라가요';

  @override
  String get finaleOmokLap2 => '새 규칙: 돌 12개, 두 개씩 놓여요';

  @override
  String get finaleOmokLap3 => '새 규칙: 돌 16개, 판이 기울어요';

  @override
  String get finaleOmokLap4 => '새 규칙: 돌 20개, 검은 돌은 무거워요';

  @override
  String get finaleOmokLap5 => '새 규칙: 돌 24개, 돌이 쉬지 않고 달려들어요';

  @override
  String get finaleOmokFive => '돌 다섯 개가 한 줄로 이어져도 끝나요.';

  @override
  String get finalePlaneLap2 => '새 규칙: 45초, 구름 속을 날아요';

  @override
  String get finalePlaneLap3 => '새 규칙: 60초, 빨간 원에서 벗어나요';

  @override
  String get finalePlaneLap4 => '새 규칙: 65초, 옆바람이 불어요';

  @override
  String get finalePlaneLap5 => '새 규칙: 75초, 빨간 원이 쉬지 않고 쫓아와요';

  @override
  String get finaleLastLap2 => '새 규칙: 빈칸이 옮겨 가요';

  @override
  String get finaleLastLap3 => '새 규칙: 빈칸 둘 가운데 하나가 닫혀요';

  @override
  String get finaleLastLap4 => '새 규칙: 네 번 내려와요. 옮겨 간 뒤 하나가 닫혀요';

  @override
  String get finaleLastLap5 => '새 규칙: 다섯 번 내려와요. 빛이 꺼지면 자리를 기억해요';

  @override
  String get finaleBlocksStatus => '쌓인 블록을 타고 오른쪽 위 문으로';

  @override
  String get finaleSudokuStatus => '문은 오른쪽 위에 있어요';

  @override
  String finaleMinesStatus(int count) {
    return '문까지 $count칸';
  }

  @override
  String finaleMergeStatus(int goal) {
    return '문이 열리는 숫자 $goal';
  }

  @override
  String finaleCardsStatus(int count) {
    return '남은 카드 $count장';
  }

  @override
  String finaleOmokStatus(int done, int goal) {
    return '밀어낸 돌 $done / $goal';
  }

  @override
  String finalePlaneStatus(int count) {
    return '문까지 $count초';
  }

  @override
  String finaleLastStatus(int done, int goal) {
    return '$done / $goal';
  }

  @override
  String get finaleOpenStatus => '문이 열렸어요';

  @override
  String get finaleDoorGuide => '도는 동안은 다치지 않아요';

  @override
  String finaleProgress(int stage, int lap) {
    return '$lap바퀴, 일곱 스테이지 가운데 $stage번째';
  }

  @override
  String get finaleRetry => '이 스테이지 다시 하기';

  @override
  String get finaleCaught => '잡혔어요';

  @override
  String finaleLapDone(int lap) {
    return '$lap바퀴를 돌았어요';
  }

  @override
  String finaleBest(String time) {
    return '가장 빠른 시간 $time';
  }

  @override
  String finaleNextRules(int lap) {
    return '$lap바퀴에는 스테이지마다 새 규칙이 하나씩 생겨요';
  }

  @override
  String finaleStartLap(int lap) {
    return '$lap바퀴 시작';
  }

  @override
  String get finaleAllDone => '이제 스테이지를 골라서 할 수 있어요';

  @override
  String get finalePick => '스테이지 고르기';

  @override
  String finalePickLap(int lap) {
    return '$lap바퀴';
  }

  @override
  String get finaleFromStart => '1바퀴부터 하기';

  @override
  String get shooterName => '비행기 슈팅';

  @override
  String get shooterTagline => '총알을 피하며 적을 맞혀요';

  @override
  String get shooterRule1 => '밀면 비행기가 움직이고 총알은 저절로 나가요.';

  @override
  String get shooterRule2 => '빨간 총알과 적을 피해요. 세 번 맞으면 끝나요.';

  @override
  String get shooterRule3 => '위험할 때 폭탄을 누르면 빨간 총알이 모두 사라져요.';

  @override
  String get shooterScore => '점수';

  @override
  String shooterStage(String stage) {
    return '단계 $stage';
  }

  @override
  String shooterStageBoss(String stage) {
    return '단계 $stage · 대장';
  }

  @override
  String get shooterPlanes => '남은 비행기';

  @override
  String shooterPlanesCount(int count) {
    return '남은 비행기 $count대';
  }

  @override
  String shooterBomb(int count) {
    return '폭탄 $count';
  }

  @override
  String get shooterHint => '화면을 밀면 움직여요';

  @override
  String get shooterBoard => '하늘 판';

  @override
  String shooterResultDetail(String best, String stage) {
    return '최고 점수 $best · 단계 $stage';
  }
}
