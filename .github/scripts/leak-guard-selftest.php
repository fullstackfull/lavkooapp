#!/usr/bin/env php
<?php

/**
 * The scan is shown REFUSING, in CI, without a secret ever reaching this repository (M-456).
 *
 * `leak-guard.php` runs on every pull request, and a green run only ever showed that this change added nothing. Whether the scanner
 * would refuse anything was proved by hand, on throwaway repositories, on somebody's machine -- which is not evidence a reader of this
 * repository can check. Planting a secret-shaped string on the remote to get a red run is forbidden, and rightly: it would be in the
 * history for good.
 *
 * So the refusals are planted HERE, at run time, in a git repository this script creates in a temporary directory and deletes. Every
 * secret-shaped string is assembled from pieces, so no line of this file is a line the scanner itself would refuse: `'AKIA'` and the
 * sixteen characters after it are two different strings until the test builds them, and the same goes for the key header, the token and
 * every one of the six markets' mobile numbers.
 *
 * It drives the REAL scanner, as a process, exactly as the CI step does -- not a copy of its rules. Each case says which rules the
 * change must break, or that it must break none; a case that disagrees prints what it got and the script exits 1.
 */

final class Planted
{
    private string $root;

    private string $base;

    public function __construct()
    {
        $this->root = sys_get_temp_dir() . '/leak-guard-selftest-' . bin2hex(random_bytes(6));
        mkdir($this->root, 0755, true);

        $this->run(['git', 'init', '-q', '-b', 'main']);
        foreach ([['user.email', 'selftest@example.test'], ['user.name', 'Self test'], ['commit.gpgsign', 'false'], ['core.hooksPath', '/dev/null']] as [$key, $value]) {
            $this->run(['git', 'config', $key, $value]);
        }

        $this->commit(['README.md' => "# a repository with nothing in it\n"], 'the base this change is read against');
        $this->base = trim($this->run(['git', 'rev-parse', 'HEAD']));
    }

    public function __destruct()
    {
        $this->run(['rm', '-rf', $this->root], at: sys_get_temp_dir());
    }

    /** @param array<string, string> $files */
    public function commit(array $files, string $message): void
    {
        foreach ($files as $path => $contents) {
            $full = $this->root . '/' . $path;
            if (! is_dir(dirname($full))) {
                mkdir(dirname($full), 0755, true);
            }
            file_put_contents($full, $contents);
        }

        $this->run(['git', 'add', '-A']);
        $this->run(['git', 'commit', '-q', '-m', $message]);
    }

    public function remove(string $path, string $message): void
    {
        $this->run(['git', 'rm', '-q', $path]);
        $this->run(['git', 'commit', '-q', '-m', $message]);
    }

    /** @return array{status: int, rules: list<string>, output: string} what the real scanner says about the planted range */
    public function scanned(string $scanner): array
    {
        $output = [];
        $status = 0;
        exec(
            'cd ' . escapeshellarg($this->root) . ' && php ' . escapeshellarg($scanner) . ' --base=' . escapeshellarg($this->base) . ' 2>&1',
            $output,
            $status,
        );

        // A finding names what it broke after two spaces: `path:line  rule` for a line, `path  rule` for a whole file, and
        // `sha path:line  rule  (in an earlier commit of this change)` for one the range only holds in its history.
        $rules = [];
        foreach ($output as $line) {
            if (preg_match('/\S\s{2,}([a-z][a-z0-9-]+)(?:\s|$)/', rtrim($line), $found) === 1) {
                $rules[] = $found[1];
            }
        }

        return ['status' => $status, 'rules' => array_values(array_unique($rules)), 'output' => implode("\n", $output)];
    }

    /** @param list<string> $command */
    private function run(array $command, ?string $at = null): string
    {
        $output = [];
        $status = 0;
        exec('cd ' . escapeshellarg($at ?? $this->root) . ' && ' . implode(' ', array_map('escapeshellarg', $command)) . ' 2>&1', $output, $status);

        if ($status !== 0 && $command[0] === 'git') {
            fwrite(STDERR, "The selftest's own git failed: " . implode(' ', $command) . "\n" . implode("\n", $output) . "\n");
            exit(1);
        }

        return implode("\n", $output);
    }
}

$scanner = __DIR__ . '/leak-guard.php';

if (! is_file($scanner)) {
    fwrite(STDERR, "leak-guard.php is not beside this script, so there is nothing to test.\n");
    exit(1);
}

/** Assembled, never written whole: each piece on its own is a string this scanner has no rule about. */
$aKeyHeader = '-----BEGIN ' . 'PRIVATE KEY' . '-----';
$anAwsKey = 'AKIA' . 'IOSFODNN7EXAMPLQ';
$aJwt = 'eyJ' . 'hbGciOiJIUzI1NiJ9' . '.' . 'eyJ' . 'zdWIiOiIxMjM0NTY3ODkw' . '.' . 'c2lnbmF0dXJlLWhlcmU';
$aPassword = 'hunter' . '2istheword';
/** Assembled in three pieces: written whole, this line would be a finding of this very scanner, and it was. */
$aUrlCarryingIt = 'https://admin:' . $aPassword . '@' . 'shop.invalid/api';
/** Assembled here so the planted FILE carries a whole address while this file carries none. */
$anAddress = 'ahmed.alotaibi' . '@' . 'gmail.com';
$anAddressInAFixture = 'noor.alsaleh' . '@' . 'gmail.com';
$anExampleAddress = 'someone' . '@' . 'example.com';
$numbers = [
    'saudi-mobile-number' => '+966' . '501234567',
    'the Emirati shape' => '+971' . '501234567',
    'the Kuwaiti shape' => '+965' . '50123456',
    'the Qatari shape' => '+974' . '33123456',
    'the Bahraini shape' => '+973' . '36123456',
    'the Omani shape' => '+968' . '79123456',
];

$cases = [];

$cases['a private key header'] = [
    'commit' => ['lib/secrets.dart' => "const key = '{$aKeyHeader}';\n"],
    'breaks' => ['private-key'],
];
$cases['a cloud access key'] = [
    'commit' => ['lib/secrets.dart' => "const id = '{$anAwsKey}';\n"],
    'breaks' => ['api-token'],
];
$cases['a signed token'] = [
    'commit' => ['lib/secrets.dart' => "const session = '{$aJwt}';\n"],
    'breaks' => ['jwt'],
];
$cases['a password inside a URL'] = [
    'commit' => ['lib/api.dart' => "const base = '{$aUrlCarryingIt}';\n"],
    'breaks' => ['url-credentials'],
];
$cases['a signing credential file'] = [
    'commit' => ['android/key.properties' => "storeFile=app.jks\n"],
    'breaks' => ['credential-file'],
];
$cases['a keystore'] = [
    'commit' => ['android/app/upload.jks' => "not a real keystore\n"],
    'breaks' => ['key-material'],
];
$cases['an environment file'] = [
    'commit' => ['.env.production' => "API=https://shop.invalid\n"],
    'breaks' => ['environment-file'],
];
$cases["a customer's e-mail address"] = [
    'commit' => ['lib/support.dart' => "const complaint = '{$anAddress}';\n"],
    'breaks' => ['email-address'],
];

foreach ($numbers as $which => $number) {
    $cases["a mobile number: {$which}"] = [
        'commit' => ['lib/support.dart' => "const called = '{$number}';\n"],
        'breaks' => [$which === 'saudi-mobile-number' ? 'saudi-mobile-number' : 'gcc-mobile-number'],
    ];
}

$cases['a secret added and taken out again in the same range'] = [
    'commit' => ['lib/secrets.dart' => "const key = '{$anAwsKey}';\n"],
    'then' => 'remove lib/secrets.dart',
    'breaks' => ['api-token'],
];

$cases['a version string, an SDK version and an eight-digit total'] = [
    'commit' => ['lib/version.dart' => "const flutter = '3.47.0';\nconst ndk = '27.0.12077973';\nconst total = 12345678;\n"],
    'breaks' => [],
];
$cases['a dialling code with no number after it'] = [
    'commit' => ['lib/markets.dart' => "const codes = ['+966', '+971', '+965', '+974', '+973', '+968'];\n"],
    'breaks' => [],
];
$cases['an invented person in a test fixture'] = [
    'commit' => ['test/fixtures/seller.dart' => "const seller = {'phone': '{$numbers['the Kuwaiti shape']}', 'mail': '{$anAddressInAFixture}'};\n"],
    'breaks' => [],
];
$cases['an address at a domain kept for examples'] = [
    'commit' => ['lib/support.dart' => "const shown = '{$anExampleAddress}';\n"],
    'breaks' => [],
];
$cases['the example environment file a repository is meant to carry'] = [
    'commit' => ['.env.example' => "API=\n"],
    'breaks' => [],
];

$failed = 0;

foreach ($cases as $name => $case) {
    $planted = new Planted();
    $planted->commit($case['commit'], 'planted: ' . $name);

    if (($case['then'] ?? '') !== '') {
        $planted->remove(array_key_first($case['commit']), 'taken out again');
    }

    $seen = $planted->scanned($scanner);
    $wanted = $case['breaks'];
    $refused = $wanted !== [];
    $agrees = $refused
        ? $seen['status'] === 1 && array_values(array_intersect($seen['rules'], $wanted)) === $wanted
        : $seen['status'] === 0;

    if ($agrees) {
        printf("  ok      %-62s %s\n", $name, $refused ? 'refused: ' . implode(', ', $wanted) : 'quiet');
        continue;
    }

    $failed++;
    printf("  FAILED  %-62s expected %s, got status %d with %s\n", $name, $refused ? 'a refusal naming ' . implode(', ', $wanted) : 'silence', $seen['status'], $seen['rules'] === [] ? 'no rule broken' : implode(', ', $seen['rules']));
    if ($seen['output'] !== '') {
        echo '          ' . str_replace("\n", "\n          ", $seen['output']) . "\n";
    }
}

$total = count($cases);

if ($failed > 0) {
    fwrite(STDERR, "\n::error::{$failed} of {$total} planted cases disagree with the scanner. A refusal that stopped working is a gate that is no longer there.\n");
    exit(1);
}

echo "\nAll {$total} planted cases agree with the scanner: every refusal still refuses and every quiet shape stays quiet.\n";
exit(0);
