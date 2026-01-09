import { chromium, BrowserContext } from "playwright";
import * as fs from "fs";

interface ArcheoPost {
  title: string;
  body: string;
  imageUrls: string[];
  sources: string[];
}

class ArcheoAutomationSystem {
  private uploader: NaverArcheoUploader;

  constructor() {
    this.uploader = new NaverArcheoUploader();
  }

  async runCompleteCycle(discoveryData: any) {
    const generatedContent = await this.generateOptimizedContent(discoveryData);

    await this.uploader.init();

    const authPath = "./data/naver_auth.json";
    if (!fs.existsSync(authPath)) {
      await this.uploader.login();
    }

    await this.uploader.uploadPost({
      title: generatedContent.title,
      content: generatedContent.body,
    });
  }

  private async generateOptimizedContent(data: any): Promise<ArcheoPost> {
    return {
      title: `[고고학 대발견] ${data.site}: ${data.mainFind}`,
      body: `[Summary Hook]\n${data.summary}\n\n[The Discovery]\n${data.details}\n\n[Scientific Evidence]\n${data.science}\n\n[Significance]\n${data.significance}\n\n[Sources]\n${data.sources.join("\n")}`,
      imageUrls: [],
      sources: data.sources,
    };
  }
}

class NaverArcheoUploader {
  private browser: any;
  private context: BrowserContext | null = null;

  async init() {
    this.browser = await chromium.launch({ headless: false });
    const storageStatePath = "./data/naver_auth.json";
    this.context = await this.browser.newContext({
      permissions: ["clipboard-read", "clipboard-write"],
      storageState: fs.existsSync(storageStatePath)
        ? storageStatePath
        : undefined,
    });
  }

  async login() {
    if (!this.context) return;
    const page = await this.context.newPage();
    await page.goto("https://nid.naver.com/nidlogin.login");
    await page.waitForURL("https://www.naver.com/", { timeout: 0 });
    await this.context.storageState({ path: "./data/naver_auth.json" });
  }

  async uploadPost(post: { title: string; content: string }) {
    if (!this.context) return;
    const page = await this.context.newPage();
    await page.goto("https://blog.naver.com/PostWrite.nhn");

    await page.waitForSelector(
      ".se-placeholder.__se_placeholder.se-ff-nanumgothic.se-fs-fs32",
    );
    await page.click(
      ".se-placeholder.__se_placeholder.se-ff-nanumgothic.se-fs-fs32",
    );
    await page.keyboard.type(post.title);

    await page.evaluate(
      (text) => navigator.clipboard.writeText(text),
      post.content,
    );
    await page.click(".se-content.se-ff-nanumgothic.se-fs-fs16");
    await page.keyboard.press("ControlOrMeta+V");
  }
}

export { ArcheoAutomationSystem };
