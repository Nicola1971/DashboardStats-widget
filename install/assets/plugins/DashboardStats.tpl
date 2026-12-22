/**
 * DashboardStats
 *
 * Dashboard Stats widget plugin for Evolution CMS
 * @author    Nicola Lambathakis
 * @category    plugin
 * @version    3.3.1
 * @license	   http://www.gnu.org/copyleft/gpl.html GNU Public License (GPL)
 * @internal    @events OnManagerWelcomeHome,OnManagerMainFrameHeaderHTMLBlock
 * @internal    @installset base
 * @internal    @modx_category Dashboard
 * @author      Nicola Lambathakis http://www.tattoocms.it/
 * @documentation Requirements: This plugin requires Evolution 1.4 or later
 * @reportissues https://github.com/Nicola1971/DashboardStats-widget/issues
 * @link
 * @lastupdate  22/12/2026
 * @internal    @properties &wdgVisibility=Show widget for:;menu;All,AdminOnly,AdminExcluded,ThisRoleOnly,ThisUserOnly;All &ThisRole=Run only for this role:;string;;;(role id) &ThisUser=Run only for this user:;string;;;(username) &wdgTitle= Stats widget Title:;string;Evo Stats  &wdgicon= widget icon:;string;fa-bar-chart-o  &iconSet=Icon set:;list;fontawesome,tabler;fontawesome  &Style= Style:;list;box,round,lite,box-mono,round-mono,lite-mono;box &wdgposition=widget position:;text;0 &wdgsizex=widget width:;list;12,6,4,3;12 &DocCountLabel= Documents count label:;string;Documents &startID= Documents count parent:;string;0 &WebUserCountLabel= Web Users label:;string;Web Users &webGroup= Users Web Group:;string;all &UserCountLabel= Manager Users label:;string;Manager Users &AdminCountLabel= Admin label:;string;Admins
 */
// plugin version, added to the CSS url so browsers load the new styles after an update
$dsVersion = '3.3.1';

// get manager role and username
$role = (int)($_SESSION['mgrRole'] ?? 0);
$user = (string)($_SESSION['mgrShortname'] ?? '');

// PHP 8: default for every property (a configuration saved with an older
// version of the plugin may not contain all of them)
$wdgVisibility     = (string)($wdgVisibility ?? 'All');
$ThisRole          = trim((string)($ThisRole ?? ''));
$ThisUser          = trim((string)($ThisUser ?? ''));
$wdgTitle          = (string)($wdgTitle ?? 'Evo Stats');
$wdgicon           = (string)($wdgicon ?? 'fa-bar-chart-o');
$iconSet           = (string)($iconSet ?? 'fontawesome');
$Style             = (string)($Style ?? 'box');
$wdgposition       = (string)($wdgposition ?? '1');
$wdgsizex          = (string)($wdgsizex ?? '12');
$DocCountLabel     = (string)($DocCountLabel ?? 'Documents');
$startID           = trim((string)($startID ?? '0'));
$WebUserCountLabel = (string)($WebUserCountLabel ?? 'Web Users');
$webGroup          = trim((string)($webGroup ?? 'all'));
$UserCountLabel    = (string)($UserCountLabel ?? 'Manager Users');
$AdminCountLabel   = (string)($AdminCountLabel ?? 'Admins');

if (!in_array($Style, array('box', 'round', 'lite', 'box-mono', 'round-mono', 'lite-mono'), true)) {
    $Style = 'box';
}
if (!in_array($wdgsizex, array('12', '6', '4', '3'), true)) {
    $wdgsizex = '12';
}
if (!in_array($iconSet, array('fontawesome', 'tabler'), true)) {
    $iconSet = 'fontawesome';
}
if ($webGroup === '') {
    $webGroup = 'all';
}

// widget visibility
$showWidget = true;
switch ($wdgVisibility) {
    case 'AdminOnly':
        $showWidget = ($role === 1);
        break;
    case 'AdminExcluded':
        $showWidget = ($role !== 1);
        break;
    case 'ThisRoleOnly':
        $showWidget = ($ThisRole !== '' && $role === (int)$ThisRole);
        break;
    case 'ThisUserOnly':
        $showWidget = ($ThisUser !== '' && $user === $ThisUser);
        break;
}

if ($showWidget) {
    $e = &$modx->Event;
    switch ($e->name) {
        /* load styles with OnManagerMainFrameHeaderHTMLBlock */
        case 'OnManagerMainFrameHeaderHTMLBlock':
            $e->output('<link type="text/css" rel="stylesheet" href="' . MODX_SITE_URL . 'assets/plugins/dashboardstats/' . $Style . '.css?v=' . $dsVersion . '">');
            break;

        case 'OnManagerWelcomeHome':
            global $_lang;
            $charset = $modx->config['modx_charset'] ?? 'UTF-8';
            $h = function ($s) use ($charset) {
                return htmlspecialchars((string)$s, ENT_QUOTES, $charset);
            };

            // get plugin id
            $pluginName = $modx->db->escape((string)$modx->event->activePlugin);
            $pluginid = (int)$modx->db->getValue(
                $modx->db->select('id', $modx->getFullTableName('site_plugins'), "name='{$pluginName}' AND disabled=0")
            );

            // config button
            $button_pl_config = '';
            if ($modx->hasPermission('edit_plugin')) {
                $cfgLabel = (string)($_lang['settings_config'] ?? 'Configuration');
                $cfgJs = $h(addslashes($cfgLabel));
                $button_pl_config = '<a data-toggle="tooltip" href="javascript:;" title="' . $h($cfgLabel) . '" class="text-muted pull-right float-right" onclick="parent.modx.popup({url:\'' . MODX_MANAGER_URL . '?a=102&id=' . $pluginid . '&tab=1\',title1:\'' . $cfgJs . '\',icon:\'fa-cog\',iframe:\'iframe\',selector2:\'#tabConfig\',position:\'center center\',width:\'80%\',height:\'80%\',hide:0,hover:0,overlay:1,overlayclose:1})" ><i class="fa fa-cog"></i> </a>';
            }
            $modx->setPlaceholder('button_pl_config', $button_pl_config);

            // documents counter
            // &startID: 0 (or empty) = all documents; otherwise one or more parent ids
            // (comma separated): counts all their descendants, at any depth
            $doctable = $modx->getFullTableName('site_content');
            $startParents = array();
            foreach (explode(',', $startID) as $pid) {
                $pid = (int)trim($pid);
                if ($pid > 0) {
                    $startParents[$pid] = $pid;
                }
            }
            if (empty($startParents)) {
                $num = (int)$modx->db->getValue($modx->db->select('COUNT(*)', $doctable));
            } else {
                $found = array();
                $level = array_values($startParents);
                while (!empty($level)) {
                    $rs = $modx->db->select('id', $doctable, 'parent IN (' . implode(',', $level) . ')');
                    $next = array();
                    while ($row = $modx->db->getRow($rs)) {
                        $cid = (int)$row['id'];
                        if (!isset($found[$cid]) && !isset($startParents[$cid])) {
                            $found[$cid] = true;
                            $next[] = $cid;
                        }
                    }
                    $level = $next;
                }
                $num = count($found);
            }

            // web users counter (from: ShowMembers v1.1c)
            $settingsVersion = (string)($modx->config['settings_version'] ?? '');
            if ((int)substr($settingsVersion, 0, 1) < 3) {
                $wua = $modx->getFullTableName('web_user_attributes');
                $wgn = $modx->getFullTableName('webgroup_names');
                $wg  = $modx->getFullTableName('web_groups');
            } else {
                $wua = $modx->getFullTableName('user_attributes');
                $wgn = $modx->getFullTableName('membergroup_names');
                $wg  = $modx->getFullTableName('member_groups');
            }
            if ($webGroup === 'all') {
                $sql = "SELECT COUNT(*) FROM {$wua} wua";
            } else {
                $webGroupEsc = $modx->db->escape($webGroup);
                $sql = "SELECT COUNT(*) FROM {$wua} wua
                        JOIN {$wg} wg ON wg.webuser = wua.internalKey
                        JOIN {$wgn} wgn ON wgn.name = '{$webGroupEsc}' AND wgn.id = wg.webgroup";
            }
            $count = (int)$modx->db->getValue($modx->db->query($sql));

            // manager users / admins counters
            $userstable = $modx->getFullTableName('user_attributes');
            $userscount = (int)$modx->db->getValue($modx->db->select('COUNT(*)', $userstable, 'role > 1'));
            $admincount = (int)$modx->db->getValue($modx->db->select('COUNT(*)', $userstable, 'role = 1'));

            // icons: Font Awesome (default) or Tabler
            // Tabler: Evo 3.5+ provides the svg() helper (blade-tabler-icons), any icon name works;
            // on older versions the icons below are bundled with the plugin (Tabler Icons, MIT)
            $tablerPaths = array(
                'file'        => '<path d="M14 3v4a1 1 0 0 0 1 1h4"/><path d="M17 21h-10a2 2 0 0 1 -2 -2v-14a2 2 0 0 1 2 -2h7l5 5v11a2 2 0 0 1 -2 2"/>',
                'users'       => '<path d="M5 7a4 4 0 1 0 8 0a4 4 0 1 0 -8 0"/><path d="M3 21v-2a4 4 0 0 1 4 -4h4a4 4 0 0 1 4 4v2"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/><path d="M21 21v-2a4 4 0 0 0 -3 -3.85"/>',
                'user'        => '<path d="M8 7a4 4 0 1 0 8 0a4 4 0 0 0 -8 0"/><path d="M6 21v-2a4 4 0 0 1 4 -4h4a4 4 0 0 1 4 4v2"/>',
                'user-shield' => '<path d="M6 21v-2a4 4 0 0 1 4 -4h2"/><path d="M22 16c0 4 -2.5 6 -3.5 6s-3.5 -2 -3.5 -6c1 0 2.5 -.5 3.5 -1.5c1 1 2.5 1.5 3.5 1.5"/><path d="M8 7a4 4 0 1 0 8 0a4 4 0 0 0 -8 0"/>',
                'chart-bar'   => '<path d="M3 13a1 1 0 0 1 1 -1h4a1 1 0 0 1 1 1v6a1 1 0 0 1 -1 1h-4a1 1 0 0 1 -1 -1l0 -6"/><path d="M15 9a1 1 0 0 1 1 -1h4a1 1 0 0 1 1 1v10a1 1 0 0 1 -1 1h-4a1 1 0 0 1 -1 -1l0 -10"/><path d="M9 5a1 1 0 0 1 1 -1h4a1 1 0 0 1 1 1v14a1 1 0 0 1 -1 1h-4a1 1 0 0 1 -1 -1l0 -14"/><path d="M4 20h14"/>'
            );
            $tablerSvg = function ($name, $size = 24) use ($tablerPaths) {
                $name = preg_replace('/[^a-z0-9-]/', '', strtolower((string)$name));
                if ($name === '') {
                    return '';
                }
                if (function_exists('svg')) {
                    try {
                        $icon = svg('tabler-' . $name, '', array('width' => $size, 'height' => $size));
                        if (is_object($icon) && method_exists($icon, 'toHtml')) {
                            return (string)$icon->toHtml();
                        }
                    } catch (\Throwable $t) {
                        // icon not available: use the bundled one
                    }
                }
                if (!isset($tablerPaths[$name])) {
                    return '';
                }
                return '<svg xmlns="http://www.w3.org/2000/svg" width="' . (int)$size . '" height="' . (int)$size . '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' . $tablerPaths[$name] . '</svg>';
            };
            $statIcon = function ($fa, $tabler, $label) use ($iconSet, $tablerSvg, $h) {
                if ($iconSet === 'tabler') {
                    $svg = $tablerSvg($tabler);
                    if ($svg !== '') {
                        return '<i title="' . $h($label) . '" class="ds-tabler">' . $svg . '</i>';
                    }
                }
                return '<i title="' . $h($label) . '" class="fa ' . $fa . ' fa-4x"></i>';
            };

            // widget header icon: with Tabler, a "tabler-name" value in &wdgicon chooses the icon
            $headIcon = $h($wdgicon);
            $headSvg = '';
            if ($iconSet === 'tabler') {
                $headName = (strpos($wdgicon, 'tabler-') === 0) ? substr($wdgicon, 7) : 'chart-bar';
                $headSvg = $tablerSvg($headName, 18);
                if ($headSvg === '' && $headName !== 'chart-bar') {
                    $headSvg = $tablerSvg('chart-bar', 18);
                }
                if ($headSvg !== '') {
                    if (function_exists('svg')) {
                        // Evo 3.5+: the header is "[+icon_html+] [+title+]" and the core styles
                        // ".widgets .card-header svg"; an unknown "tabler-" icon leaves icon_html empty,
                        // so the svg at the start of the title takes the place of the icon, as in the system widgets
                        $headIcon = 'tabler-dashboardstats';
                        $headSvg = $headSvg . ' ';
                    } else {
                        // Evo 1.4: the header is '<i class="fa [+icon+]"></i> [+title+]', the empty <i>
                        // is followed by a space: the negative margin removes it
                        $headIcon = '';
                        $headSvg = '<span class="ds-head-icon" style="display:inline-block;line-height:0;vertical-align:middle;margin:-2px .25em 0 -.25em">' . $headSvg . '</span>';
                    }
                }
            }

            /* Widget Box */
            $WidgetOutput = '
<div class="container">
<div class="row">
<div class="col-lg-3 col-sm-6 col-xs-6">
<div class="statbox sblue">
<div class="staticon">' . $statIcon('fa-file', 'file', $DocCountLabel) . '</div>
<div class="count"><h3> ' . $num . ' </h3> ' . $h($DocCountLabel) . ' </div>
</div>
</div>

<div class="col-lg-3 col-sm-6 col-xs-6">
<div class="statbox sgreen">
<div class="staticon">' . $statIcon('fa-users', 'users', $WebUserCountLabel) . '</div>
<div class="count"><h3 class="counter"> ' . $count . ' </h3> ' . $h($WebUserCountLabel) . ' </div>
</div>
</div>

<div class="col-lg-3 col-sm-6 col-xs-6">
<div class="statbox syellow">
<div class="staticon">' . $statIcon('fa-user', 'user', $UserCountLabel) . '</div>
<div class="count"><h3 class="counter"> ' . $userscount . ' </h3> ' . $h($UserCountLabel) . ' </div>
</div>
</div>

<div class="col-lg-3 col-sm-6 col-xs-6">
<div class="statbox sred">
<div class="staticon">' . $statIcon('fa-user-md', 'user-shield', $AdminCountLabel) . '</div>
<div class="count"><h3 class="counter"> ' . $admincount . ' </h3> ' . $h($AdminCountLabel) . ' </div>
</div>
</div>
</div>
</div>
';

            // add the widget to the system widgets (do not replace the array)
            $widgets = (isset($widgets) && is_array($widgets)) ? $widgets : array();
            $widgets['DashboardStats'] = array(
                'menuindex' => $wdgposition,
                'id'        => 'DashboardStats' . $pluginid,
                'cols'      => 'col-md-' . $wdgsizex,
                // empty: the widget follows the colors of the manager theme
                'headAttr'  => '',
                'bodyAttr'  => '',
                'icon'      => $headIcon,
                'title'     => $headSvg . $h($wdgTitle) . ' ' . $button_pl_config,
                'body'      => '<div class="col-lg-12 col-md-12 col-sm-12 statcontainer">' . $WidgetOutput . ' </div>'
            );
            $e->output(serialize($widgets));
            break;
    }
}
