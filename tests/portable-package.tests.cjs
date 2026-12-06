const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const os = require('node:os');
const cp = require('node:child_process');

const root = path.resolve(__dirname, '..');
const context = {
  HtmlService: {
    createHtmlOutputFromFile(name) {
      return { getContent: () => fs.readFileSync(path.join(root, name + '.html'), 'utf8') };
    }
  }
};
vm.createContext(context);
vm.runInContext(fs.readFileSync(path.join(root, 'Code.gs'), 'utf8'), context);

const cfg = context.normalizeCfg_({
  orgName: '測試主辦單位', event: 'portable-test', eventName: '可攜部署測試',
  reportPassword: 'testpass123', registrationMode: 'single', paymentOptions: ['現金'],
  items: [{ name: '測試品項', pricingMode: 'fixed', price: 100, unit: '份' }],
  dbId: '0123456789abcdef0123456789abcdef'
});
const files = context.buildFiles_(cfg);
const byName = new Map(files.map(file => [file.name, file.content]));
for (const name of ['自動部署.bat', 'deployment-bootstrap.ps1', 'deployment-menu.ps1', 'deployment-account.ps1', 'deploy.ps1']) {
  assert.ok(byName.has(name), `產包缺少 ${name}`);
}
assert.ok(byName.get('自動部署.bat').includes('deployment-bootstrap.ps1'));
assert.equal(byName.get('deployment-bootstrap.ps1').charCodeAt(0), 0xfeff, 'Windows PowerShell 需 UTF-8 BOM');
assert.ok(byName.get('deployment-bootstrap.ps1').startsWith('\ufeffparam('));
assert.ok(!byName.get('deployment-bootstrap.ps1').includes('\\xef\\xbb\\xbf'));
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'portable-package-'));
try {
  const script = path.join(temp, 'deployment-bootstrap.ps1');
  fs.writeFileSync(script, byName.get('deployment-bootstrap.ps1'), 'utf8');
  const parse = '[System.Management.Automation.Language.Parser]::ParseFile($args[0],[ref]$null,[ref]$errors)|Out-Null; if($errors.Count){$errors|Out-String|Write-Error; exit 1}';
  const result = cp.spawnSync('powershell.exe', ['-NoProfile', '-Command', parse, script], { encoding: 'utf8' });
  assert.equal(result.status, 0, `Windows PowerShell 無法解析產出的腳本：${result.stderr}`);
} finally {
  fs.rmSync(temp, { recursive: true, force: true });
}
console.log('portable package generation tests: OK');
