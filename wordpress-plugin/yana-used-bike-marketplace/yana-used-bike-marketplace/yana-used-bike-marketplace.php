<?php
/**
 * Plugin Name: Yana Used Bike Marketplace
 * Description: Free, approval based used motorcycle marketplace API for the Yana mobile app.
 * Version: 1.1.0
 * Author: Yana Worldwide
 * Requires PHP: 7.4
 */
if (!defined('ABSPATH')) { exit; }

final class Yana_Used_Bike_Marketplace {
    const VERSION = '1.1.0';
    const NS = 'yana-bikes/v1';
    private static $instance;
    public static function boot() { if (!self::$instance) self::$instance = new self(); return self::$instance; }
    private function __construct() { register_activation_hook(__FILE__, [$this, 'activate']); add_action('rest_api_init', [$this, 'routes']); add_action('admin_menu',[$this,'admin_menu']); add_action('admin_post_yana_bike_review',[$this,'admin_review_post']); }
    private function table($suffix) { global $wpdb; return $wpdb->prefix . 'yana_bike_' . $suffix; }
    public function activate() {
        global $wpdb; require_once ABSPATH . 'wp-admin/includes/upgrade.php';
        $collate = $wpdb->get_charset_collate();
        dbDelta("CREATE TABLE {$this->table('listings')} (
          id bigint(20) unsigned NOT NULL AUTO_INCREMENT, seller_id bigint(20) unsigned NOT NULL,
          status varchar(20) NOT NULL DEFAULT 'pending', data longtext NOT NULL, photos longtext NULL,
          created_at datetime NOT NULL, updated_at datetime NOT NULL, PRIMARY KEY  (id), KEY seller_id (seller_id), KEY status (status)
        ) $collate;");
    }
    public function routes() {
        register_rest_route(self::NS, '/listings', [
          ['methods'=>'GET','callback'=>[$this,'browse'],'permission_callback'=>'__return_true'],
          ['methods'=>'POST','callback'=>[$this,'create_listing'],'permission_callback'=>[$this,'logged_in']],
        ]);
        register_rest_route(self::NS, '/listings/(?P<id>\d+)', [
          ['methods'=>'GET','callback'=>[$this,'details'],'permission_callback'=>'__return_true'],
          ['methods'=>'PATCH','callback'=>[$this,'update_listing'],'permission_callback'=>[$this,'logged_in']],
          ['methods'=>'DELETE','callback'=>[$this,'delete_listing'],'permission_callback'=>[$this,'logged_in']],
        ]);
        register_rest_route(self::NS, '/me/listings', ['methods'=>'GET','callback'=>[$this,'my_listings'],'permission_callback'=>[$this,'logged_in']]);
        register_rest_route(self::NS, '/media', ['methods'=>'POST','callback'=>[$this,'upload_photo'],'permission_callback'=>[$this,'logged_in']]);
        register_rest_route(self::NS, '/admin/listings', ['methods'=>'GET','callback'=>[$this,'admin_listings'],'permission_callback'=>[$this,'admin_only']]);
        register_rest_route(self::NS, '/admin/listings/(?P<id>\d+)/status', ['methods'=>'POST','callback'=>[$this,'admin_status'],'permission_callback'=>[$this,'admin_only']]);
        register_rest_route(self::NS, '/admin/summary', ['methods'=>'GET','callback'=>[$this,'admin_summary'],'permission_callback'=>[$this,'admin_only']]);
    }
    public function logged_in() { return is_user_logged_in(); }
    public function admin_only() { return current_user_can('manage_options'); }
    private function err($message, $status=400) { return new WP_Error('yana_bike_error', $message, ['status'=>$status]); }
    private function decode($row) { $d=json_decode($row->data,true); if(!is_array($d))$d=[]; $d['id']=(int)$row->id; $d['status']=$row->status; $d['photos']=json_decode($row->photos ?: '[]',true) ?: []; $d['created_at']=$row->created_at; return $d; }
    private function get_row($id) { global $wpdb; return $wpdb->get_row($wpdb->prepare("SELECT * FROM {$this->table('listings')} WHERE id=%d",$id)); }
    public function browse($request) {
        global $wpdb; $p=max(1,(int)$request->get_param('page')); $limit=min(30,max(1,(int)($request->get_param('per_page') ?: 20))); $where="status='active'"; $args=[];
        foreach(['brand','model','city','state','fuel_type','seller_type'] as $key) { $v=sanitize_text_field((string)$request->get_param($key)); if($v!=='') { $where.=" AND JSON_UNQUOTE(JSON_EXTRACT(data,%s)) LIKE %s"; $args[]='$.' . $key; $args[]='%'.$wpdb->esc_like($v).'%'; } }
        $sql="SELECT * FROM {$this->table('listings')} WHERE $where ORDER BY created_at DESC LIMIT %d OFFSET %d"; $args[]=$limit; $args[]=($p-1)*$limit;
        $rows=$wpdb->get_results($wpdb->prepare($sql,$args)); return array_map(function($r){$d=$this->decode($r); unset($d['registration_number']); $d['seller_name']=isset($d['seller_name'])?sanitize_text_field($d['seller_name']):'Seller'; return $d;},$rows);
    }
    public function details($request) {
        $row=$this->get_row((int)$request['id']); if(!$row || $row->status!=='active')return $this->err('Listing not found',404);
        $d=$this->decode($row); unset($d['registration_number']); return $d;
    }
    private function clean_listing($raw) {
        $allowed=['brand','model','variant','manufacturing_year','registration_year','registration_state','registration_number','km','fuel_type','transmission','colour','previous_owners','condition','engine_condition','accident_history','insurance_validity','insurance_type','rc_available','puc_available','loan_pending','service_history','modifications','reason','price','original_price','negotiable','finance_pending','seller_name','mobile','whatsapp','email','state','city','area','seller_type','description'];
        $out=[]; foreach($allowed as $k) { if(!isset($raw[$k]))continue; $v=$raw[$k]; $out[$k]=is_scalar($v)?sanitize_textarea_field((string)$v):''; }
        foreach(['manufacturing_year','registration_year','km','previous_owners','price','original_price'] as $n) if(isset($out[$n]))$out[$n]=absint($out[$n]);
        if(empty($out['brand'])||empty($out['model'])||empty($out['price'])||empty($out['seller_name'])||empty($out['mobile'])||empty($out['city']))return new WP_Error('invalid_listing','Brand, model, price, seller name, phone and city are required.');
        $out['mobile']=preg_replace('/\D+/','',$out['mobile']); if(strlen($out['mobile'])<10)return new WP_Error('invalid_phone','Enter a valid mobile number.');
        if(isset($out['whatsapp']))$out['whatsapp']=preg_replace('/\D+/','',$out['whatsapp']);if(empty($out['whatsapp']))$out['whatsapp']=$out['mobile'];
        if(!is_email($out['email'] ?? '')) $out['email']='';
        return $out;
    }
    public function create_listing($request) {
        $raw=$request->get_json_params(); $data=$this->clean_listing(is_array($raw)?$raw:[]); if(is_wp_error($data))return $data;
        $submission_key='yana_bike_listing_count_'.get_current_user_id();$submission_count=(int)get_transient($submission_key);if($submission_count>=5)return $this->err('Daily listing limit reached. Please try again tomorrow.',429);
        if(!empty($data['registration_number'])){global $wpdb;$existing=$wpdb->get_results($wpdb->prepare("SELECT data FROM {$this->table('listings')} WHERE seller_id=%d AND status IN ('pending','active')",get_current_user_id()));foreach($existing as $e){$old=json_decode($e->data,true)?:[];if(strtoupper(preg_replace('/\s+/','',$old['registration_number']??''))===strtoupper(preg_replace('/\s+/','',$data['registration_number']))&&strtoupper($old['registration_state']??'')===strtoupper($data['registration_state']??''))return $this->err('This registration number already has a pending or active listing.',409);}}
        $photos=is_array($raw['photos']??null)?array_values(array_unique(array_filter(array_map(function($url){return is_scalar($url)?esc_url_raw((string)$url):'';},$raw['photos'])))):[]; if(count($photos)<5||count($photos)>10)return $this->err('Upload 5 to 10 bike photos before submitting.');
        foreach($photos as $photo){$attachment=attachment_url_to_postid($photo);if(!$attachment||(int)get_post_field('post_author',$attachment)!==get_current_user_id())return $this->err('Every bike photo must be uploaded from this seller account.');}
        global $wpdb; $now=current_time('mysql'); $wpdb->insert($this->table('listings'),['seller_id'=>get_current_user_id(),'status'=>'pending','data'=>wp_json_encode($data),'photos'=>wp_json_encode($photos),'created_at'=>$now,'updated_at'=>$now],['%d','%s','%s','%s','%s','%s']);set_transient($submission_key,$submission_count+1,DAY_IN_SECONDS);
        return new WP_REST_Response(['id'=>(int)$wpdb->insert_id,'status'=>'pending','message'=>'Listing submitted for admin approval.'],201);
    }
    public function update_listing($request) {
        global $wpdb; $row=$this->get_row((int)$request['id']); if(!$row)return $this->err('Listing not found',404);
        if((int)$row->seller_id!==get_current_user_id()&&!current_user_can('manage_options'))return $this->err('Not allowed',403);
        $raw=$request->get_json_params(); $merged=array_merge(json_decode($row->data,true)?:[],is_array($raw)?$raw:[]); $data=$this->clean_listing($merged); if(is_wp_error($data))return $data;
        $old_data=json_decode($row->data,true)?:[];
        $photos=is_array($raw['photos']??null)?array_slice(array_map('esc_url_raw',$raw['photos']),0,10):json_decode($row->photos,true);
        $wpdb->update($this->table('listings'),['data'=>wp_json_encode($data),'photos'=>wp_json_encode($photos),'status'=>'pending','updated_at'=>current_time('mysql')],['id'=>$row->id]); return ['ok'=>true,'status'=>'pending'];
    }
    public function delete_listing($request) { global $wpdb; $row=$this->get_row((int)$request['id']); if(!$row)return $this->err('Listing not found',404); if((int)$row->seller_id!==get_current_user_id()&&!current_user_can('manage_options'))return $this->err('Not allowed',403); $wpdb->delete($this->table('listings'),['id'=>$row->id]); return ['ok'=>true]; }
    public function my_listings() { global $wpdb; $rows=$wpdb->get_results($wpdb->prepare("SELECT * FROM {$this->table('listings')} WHERE seller_id=%d ORDER BY created_at DESC",get_current_user_id())); return array_map([$this,'decode'],$rows); }
    public function upload_photo($request) {
        $upload_key='yana_bike_upload_count_'.get_current_user_id();$upload_count=(int)get_transient($upload_key);if($upload_count>=30)return $this->err('Photo upload limit reached. Try again later.',429);
        if(empty($_FILES['file']))return $this->err('Photo file is required.'); $f=$_FILES['file']; if($f['error']!==UPLOAD_ERR_OK || $f['size']>12*1024*1024)return $this->err('Photo upload failed or exceeds 12 MB.');
        $check=wp_check_filetype_and_ext($f['tmp_name'],$f['name']); if(!in_array($check['type'],['image/jpeg','image/png','image/webp'],true))return $this->err('Only JPG, PNG and WebP photos are allowed.');
        require_once ABSPATH.'wp-admin/includes/file.php'; require_once ABSPATH.'wp-admin/includes/image.php';
        $upload=wp_handle_upload($f,['test_form'=>false,'mimes'=>['jpg|jpeg'=>'image/jpeg','png'=>'image/png','webp'=>'image/webp']]); if(isset($upload['error']))return $this->err($upload['error']);
        $attachment=wp_insert_attachment(['post_mime_type'=>$upload['type'],'post_title'=>sanitize_file_name($f['name']),'post_status'=>'inherit','post_author'=>get_current_user_id()],$upload['file']); if(is_wp_error($attachment))return $this->err('Could not save photo.',500); wp_update_attachment_metadata($attachment,wp_generate_attachment_metadata($attachment,$upload['file']));set_transient($upload_key,$upload_count+1,HOUR_IN_SECONDS); return ['url'=>esc_url_raw($upload['url']),'id'=>(int)$attachment];
    }
    public function admin_listings($request) { global $wpdb; $status=sanitize_key((string)$request->get_param('status')); $sql="SELECT * FROM {$this->table('listings')}"; if(in_array($status,['pending','active','rejected','sold'],true))$sql.=$wpdb->prepare(' WHERE status=%s',$status); $rows=$wpdb->get_results($sql.' ORDER BY created_at DESC LIMIT 200'); return array_map([$this,'decode'],$rows); }
    public function admin_status($request) { $status=sanitize_key((string)$request->get_param('status')); if(!in_array($status,['active','rejected','sold'],true))return $this->err('Invalid listing status.'); global $wpdb; $row=$this->get_row((int)$request['id']); if(!$row)return $this->err('Listing not found.',404); $wpdb->update($this->table('listings'),['status'=>$status,'updated_at'=>current_time('mysql')],['id'=>$row->id]); return ['ok'=>true,'id'=>(int)$row->id,'status'=>$status]; }
    public function admin_summary() { global $wpdb; $t=$this->table('listings'); return ['users'=>(int)$wpdb->get_var("SELECT COUNT(ID) FROM {$wpdb->users}"),'sellers'=>(int)$wpdb->get_var("SELECT COUNT(DISTINCT seller_id) FROM $t"),'total_listings'=>(int)$wpdb->get_var("SELECT COUNT(*) FROM $t"),'pending'=>(int)$wpdb->get_var($wpdb->prepare("SELECT COUNT(*) FROM $t WHERE status=%s",'pending')),'active'=>(int)$wpdb->get_var($wpdb->prepare("SELECT COUNT(*) FROM $t WHERE status=%s",'active')),'sold'=>(int)$wpdb->get_var($wpdb->prepare("SELECT COUNT(*) FROM $t WHERE status=%s",'sold'))]; }
    public function admin_menu() { add_menu_page('Used Bikes','Used Bikes','manage_options','yana-used-bikes',[$this,'admin_page'],'dashicons-motorcycle',57); }
    public function admin_page() {
        if(!current_user_can('manage_options'))return; global $wpdb;
        $status=sanitize_key($_GET['status']??'pending'); if(!in_array($status,['pending','active','rejected','sold','all'],true))$status='pending';
        $rows=$wpdb->get_results($status==='all'?"SELECT * FROM {$this->table('listings')} ORDER BY created_at DESC LIMIT 200":$wpdb->prepare("SELECT * FROM {$this->table('listings')} WHERE status=%s ORDER BY created_at DESC LIMIT 200",$status));
        $summary=$this->admin_summary(); echo '<div class="wrap"><h1>Used motorcycle listings</h1><p><strong>Users:</strong> '.(int)$summary['users'].' &nbsp; <strong>Sellers:</strong> '.(int)$summary['sellers'].' &nbsp; <strong>Total:</strong> '.(int)$summary['total_listings'].' &nbsp; <strong>Pending:</strong> '.(int)$summary['pending'].' &nbsp; <strong>Active:</strong> '.(int)$summary['active'].' &nbsp; <strong>Sold:</strong> '.(int)$summary['sold'].'</p><p>';
        foreach(['pending'=>'Pending','active'=>'Active','rejected'=>'Rejected','sold'=>'Sold','all'=>'All'] as $s=>$label)echo '<a class="button" style="margin-right:6px" href="'.esc_url(add_query_arg(['page'=>'yana-used-bikes','status'=>$s],admin_url('admin.php'))).'">'.esc_html($label).'</a>';
        echo '</p><table class="widefat striped"><thead><tr><th>Bike</th><th>Seller</th><th>Price</th><th>City</th><th>Photos</th><th>Status</th><th>Review</th></tr></thead><tbody>';
        if(!$rows)echo '<tr><td colspan="7">No listings found.</td></tr>';
        foreach($rows as $row){$d=$this->decode($row);$photos=$d['photos']??[];echo '<tr><td><strong>'.esc_html(($d['brand']??'').' '.($d['model']??'')).'</strong><br>'.esc_html(($d['manufacturing_year']??'').' • '.($d['km']??'').' km').'</td><td>'.esc_html($d['seller_name']??'').'<br>'.esc_html($d['mobile']??'').'</td><td>₹'.esc_html(number_format_i18n((int)($d['price']??0))).'</td><td>'.esc_html($d['city']??'').'</td><td>';foreach(array_slice($photos,0,5) as $url)echo '<a target="_blank" rel="noopener" href="'.esc_url($url).'">Photo</a> ';echo '</td><td>'.esc_html($row->status).'</td><td>';
          if(in_array($row->status,['pending','active'],true))foreach(['active'=>'Approve','rejected'=>'Reject','sold'=>'Mark sold'] as $next=>$label){echo '<form style="display:inline-block;margin:2px" method="post" action="'.esc_url(admin_url('admin-post.php')).'"><input type="hidden" name="action" value="yana_bike_review"><input type="hidden" name="listing_id" value="'.(int)$row->id.'"><input type="hidden" name="status" value="'.esc_attr($next).'">';wp_nonce_field('yana_bike_review_'.(int)$row->id);submit_button($label,'small','submit',false);echo '</form>';}
          echo '</td></tr>';}
        echo '</tbody></table></div>';
    }
    public function admin_review_post() {
        if(!current_user_can('manage_options'))wp_die('Not allowed.'); $id=absint($_POST['listing_id']??0); check_admin_referer('yana_bike_review_'.$id); $status=sanitize_key($_POST['status']??''); if(!in_array($status,['active','rejected','sold'],true))wp_die('Invalid status.'); global $wpdb; $wpdb->update($this->table('listings'),['status'=>$status,'updated_at'=>current_time('mysql')],['id'=>$id]); wp_safe_redirect(add_query_arg(['page'=>'yana-used-bikes','status'=>'pending'],admin_url('admin.php'))); exit;
    }
}
Yana_Used_Bike_Marketplace::boot();
