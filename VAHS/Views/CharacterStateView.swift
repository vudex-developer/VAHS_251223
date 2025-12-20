import SwiftUI
import AVKit

// CharacterStatus를 사용하는 View
struct CharacterStateView: View {
    @ObservedObject var vaHealthManager: VAHealthKitManager
    @State private var sleepHours: Double = 0.0
    @State private var isUpdatingSleep = false
    @State private var player: AVPlayer?
    
    // 초기화 시 현재 수면 시간 가져오기
    init(vaHealthManager: VAHealthKitManager) {
        self.vaHealthManager = vaHealthManager
        // 현재 저장된 수면 시간이 있으면 사용, 없으면 0으로 시작
        let initialSleep = vaHealthManager.characterStatus.sleep
        _sleepHours = State(initialValue: initialSleep > 0 ? initialSleep : 0.0)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 배경 동영상 플레이어
                VideoPlayerView(videoName: characterVideoName)
                    .edgesIgnoringSafeArea(.all)
                
                // UI 요소들
                VStack(spacing: 0) {
                    // 상단 여백 추가 (노치 영역 비우기)
                    Spacer()
                        .frame(height: 50)
                    
                    // 상단 컨트롤 영역
                    HStack {
                        // 프로필 이미지
                        Image("Profile_luke")
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 40, height: 40)
                            .clipShape(Circle())
                            .background(
                                Circle()
                                    .fill(Color.white.opacity(0.3))
                                    .frame(width: 44, height: 44)
                            )
                        
                        Spacer()
                        
                        // 수면 시간 컨트롤
                        sleepTimeControl
                        
                        Spacer()
                        
                        // Update 버튼
                        Button("Update") {
                            Task {
                                try? await vaHealthManager.refreshLatestData()
                            }
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.7))
                        .cornerRadius(20)
                    }
                    .padding(.horizontal)
                    
                    // 앱 타이틀을 상태 텍스트로 변경
                    Text(moodToText(vaHealthManager.characterStatus.mood))
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.top, 10)
                    
                    Spacer()
                    
                    // 하단 상태 정보 영역
                    VStack(spacing: 12) {
                        StatusBar(label: "Energy", value: vaHealthManager.characterStatus.energy, color: .blue)
                        StatusBar(label: "Health", value: vaHealthManager.characterStatus.health, color: .green)
                        StatusBar(label: "Stamina", value: vaHealthManager.characterStatus.stamina, color: .orange)
                        StatusBar(label: "Stress", value: vaHealthManager.characterStatus.stress, color: .red)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 120)  // 탭바를 위한 충분한 여백 확보
                }
            }
        }
    }
    
    // 수면 시간 컨트롤 뷰
    private var sleepTimeControl: some View {
        HStack(spacing: 12) {
            // 달 아이콘
            Image(systemName: "moon.fill")
                .foregroundColor(.blue)
                .font(.system(size: 16))
            
            // 수면 시간 표시
            Text(String(format: "%.1f", sleepHours) + "시간")
                .foregroundColor(.white)
                .font(.system(size: 16))
                .frame(width: 70, alignment: .center)
            
            // 마이너스 버튼
            Button {
                updateSleepTime(newValue: sleepHours - 0.5)
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(Color.white.opacity(0.2)))
            }
            .disabled(sleepHours <= 0 || isUpdatingSleep)
            
            // 플러스 버튼
            Button {
                updateSleepTime(newValue: sleepHours + 0.5)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(Color.white.opacity(0.2)))
            }
            .disabled(sleepHours >= 12 || isUpdatingSleep)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.3))
        .cornerRadius(20)
    }
    
    // 캐릭터 상태에 따른 동영상 이름 반환
    private var characterVideoName: String {
        switch vaHealthManager.characterStatus.mood {
        case .normal: return "Happy"
        case .stressed: return "Anxiety"
        case .tired: return "Tired"
        case .energetic: return "Active"
        case .relaxed: return "Relaxed"
        case .sleepy: return "Sleep"
        }
    }
    
    // 캐릭터 상태에 따른 텍스트 반환
    private func moodToText(_ mood: VAHSCharacterStatus.CharacterMood) -> String {
        switch mood {
        case .normal: return "Good!"
        case .stressed: return "Argh!"
        case .tired: return "Tired..."
        case .energetic: return "YEAH!"
        case .relaxed: return "Chill~"
        case .sleepy: return "Zzz..."
        }
    }
    
    // 수면 시간 업데이트 함수
    private func updateSleepTime(newValue: Double) {
        guard !isUpdatingSleep else { return }
        isUpdatingSleep = true
        let validHours = min(max(newValue, 0), 12)
        sleepHours = validHours
        Task {
            await vaHealthManager.updateSleepHoursOnly(validHours)
            isUpdatingSleep = false
        }
    }
}

// AVPlayerViewController를 사용하는 UIViewControllerRepresentable
struct PlayerViewController: UIViewControllerRepresentable {
    let player: AVPlayer
    
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = false
        controller.videoGravity = .resizeAspectFill
        return controller
    }
    
    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        // 업데이트 필요 없음
    }
}

// VideoPlayerView 수정
struct VideoPlayerView: View {
    let videoName: String
    @State private var player: AVPlayer?
    @State private var isVideoLoaded = false
    @State private var playerItemObserver: NSObjectProtocol?
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if isVideoLoaded, let player = player {
                    // PlayerLayerView 대신 PlayerViewController 사용
                    PlayerViewController(player: player)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .onAppear {
                            player.play()
                        }
                        .onDisappear {
                            player.pause()
                        }
                } else {
                    // 동영상이 로드되지 않았을 때 대체 이미지 표시
                    Image("\(videoName)_New")
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                }
            }
            .edgesIgnoringSafeArea(.all)
            .onAppear {
                setupPlayer()
            }
            .onChange(of: videoName) { _ in
                setupPlayer()
            }
        }
    }
    
    private func setupPlayer() {
        // 기존 플레이어 정리
        player?.pause()
        player = nil
        isVideoLoaded = false
        
        // 파일명 형식을 "상태_Video.mp4"로 변경
        guard let url = Bundle.main.url(forResource: "\(videoName)_Video", withExtension: "mp4") else {
            print("비디오 파일을 찾을 수 없음: \(videoName)_Video.mp4")
            return
        }
        
        // 새 플레이어 설정
        let newPlayer = AVPlayer(url: url)
        
        // 기존 옵저버 제거
        if let observer = playerItemObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        
        // 동영상 반복 재생 설정
        if let playerItem = newPlayer.currentItem {
            playerItemObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: playerItem,
                queue: .main
            ) { _ in
                newPlayer.seek(to: .zero)
                newPlayer.play()
            }
        }
        
        // 플레이어 준비 완료 후 상태 업데이트
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.player = newPlayer
            self.isVideoLoaded = true
        }
    }
}

// 상태 바 컴포넌트
struct StatusBar: View {
    let label: String
    let value: Double
    let color: Color
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 70, alignment: .leading)
            
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Color.white.opacity(0.3))
                    .frame(height: 8)
                    .cornerRadius(4)
                
                Rectangle()
                    .fill(color)
                    .frame(width: CGFloat(value) / 100 * UIScreen.main.bounds.width * 0.6, height: 8)
                    .cornerRadius(4)
            }
            
            Text("\(Int(value))%")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 50, alignment: .trailing)
        }
    }
}

#Preview {
    CharacterStateView(
        vaHealthManager: VAHealthKitManager()
    )
} 
