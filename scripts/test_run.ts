import { ArcheoAutomationSystem } from "./archeo_system";

async function runTest() {
  const system = new ArcheoAutomationSystem();

  const discoveryData = {
    site: "폼페이 (Pompeii)",
    mainFind: "보존 상태가 완벽한 프레스코화와 명문",
    summary:
      "베수비오 화산 폭발의 잿더미 속에서, 당시의 생활상을 고스란히 담은 프레스코화가 발견되었습니다.",
    details:
      "이번 발굴팀은 제9구역(Regio IX)에서 정교한 신화적 장면이 묘사된 벽화를 발굴했습니다. 특히 파리스의 심판 장면은 색감이 2,000년 전 그대로 유지되어 있습니다.",
    science:
      "X선 형광 분석(XRF)과 라만 분광법을 통해 사용된 안료가 아프리카와 동방에서 수입된 희귀 원료임이 밝혀졌습니다. 탄소 연대 측정은 서기 79년 직전의 보수 흔적을 가리킵니다.",
    significance:
      "이 발견은 당시 상류층의 예술적 취향뿐만 아니라 로마 제국의 광범위한 무역망을 실증하는 중요한 증거입니다.",
    sources: [
      "Pompeii Sites Official Report (2025)",
      "Journal of Archaeological Science",
      "National Geographic History",
    ],
  };

  try {
    await system.runCompleteCycle(discoveryData);
    console.log("SUCCESS");
  } catch (error) {
    console.error("FAILURE", error);
  }
}
