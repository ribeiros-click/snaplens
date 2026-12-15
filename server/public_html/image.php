<?php
declare(strict_types=1);
require __DIR__ . '/lib.php';

header('Cache-Control: no-store, max-age=0');
header('X-Content-Type-Options: nosniff');
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
if ($method !== 'GET' && $method !== 'HEAD') {
    header('Allow: GET, HEAD');
    http_response_code(405);
    exit;
}
$id = valid_id($_GET['id'] ?? null);
$m = $id ? read_meta($id) : null;
if (!$m || is_expired($m) || (!empty($m['once']) && (int) $m['views'] >= 1)) {
    if ($m) { delete_share($id); }
    http_response_code(410);
    header('Content-Type: text/plain; charset=utf-8');
    exit('Link expirado, consumido ou inexistente.');
}
$path = FILES_DIR . "/$id." . $m['ext'];
$stream = @fopen($path, 'rb');
if ($stream === false) { http_response_code(!empty($m['once']) ? 410 : 404); exit; }
$size = fstat($stream)['size'];
// HEAD não entrega pixels e não consome a visualização.
if ($method === 'GET' && !empty($m['once'])) {
    if (!claim_once($id)) {
        fclose($stream);
        http_response_code(410);
        exit('Esta imagem já foi visualizada.');
    }
    // O descritor aberto permite terminar a entrega, enquanto o arquivo e o link já foram apagados.
    delete_share($id);
}
header('Content-Type: ' . $m['mime']);
header('Content-Length: ' . (string) $size);
if (isset($_GET['dl'])) { header("Content-Disposition: attachment; filename=\"snaplens-$id." . $m['ext'] . '"'); }
if ($method === 'GET') { fpassthru($stream); }
fclose($stream);
