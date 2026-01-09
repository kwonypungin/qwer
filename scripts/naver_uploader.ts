import { chromium, BrowserContext, Page } from "playwright";
import * as fs from "fs";

/**
 * Naver Blog Automation Uploader (2025 Prototype)
 * Uses Clipboard API + Playwright to bypass SmartEditor One restrictions.
 */

interface BlogPost {
  title: string;
  content: string;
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

    console.log("Please login manually in the browser window...");
    await page.waitForURL("https://www.naver.com/", { timeout: 0 });

    await this.context.storageState({ path: "./data/naver_auth.json" });
    console.log("Session saved to ./data/naver_auth.json");
  }

  async uploadPost(post: BlogPost) {
    if (!this.context) return;
    const page = await this.context.newPage();

    await page.goto("https://blog.naver.com/PostWrite.nhn");

    await page.click(
      ".se-placeholder.__se_placeholder.se-ff-nanumgothic.se-fs-fs32",
    );
    await page.keyboard.type(post.title);

    await page.evaluate((text) => {
      return navigator.clipboard.writeText(text);
    }, post.content);

    await page.click(".se-content.se-ff-nanumgothic.se-fs-fs16");
    await page.keyboard.press("ControlOrMeta+V");

    console.log("Content pasted successfully.");
  }

  async close() {
    await this.browser.close();
  }
}

async function runAutomation() {
  const uploader = new NaverArcheoUploader();
  await uploader.init();

  if (!fs.existsSync("./data/naver_auth.json")) {
    await uploader.login();
  }

  const mockPost: BlogPost = {
    title: "[고고학 대발견] 사카라의 잠들지 않는 파라오, 4,000년 만의 부활",
    content: `사카라 사막의 뜨거운 모래 아래에서 발견된 내용...`,
  };

  await uploader.uploadPost(mockPost);
}
