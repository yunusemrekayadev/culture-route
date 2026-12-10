INSERT INTO venues VALUES
('pier','Pier Arts House','İskele Sanat Evi','Kadıköy, Istanbul','Kadıköy, İstanbul',true),
('courtyard','The Courtyard','Avlu','Karaköy, Istanbul','Karaköy, İstanbul',true),
('hill','Hill Room','Tepe Salonu','Beyoğlu, Istanbul','Beyoğlu, İstanbul',false);
INSERT INTO organizers VALUES
('civic-arts','Civic Arts Collective','Kent Sanat Kolektifi'),
('street-screen','Street Screen Society','Sokak Sineması Topluluğu');

WITH examples(id,venue,organizer,title_en,title_tr,summary_en,summary_tr,access_en,access_tr,day,hour,category,captions,status) AS (
  VALUES
  ('blue-clay','pier','civic-arts','Blue Clay Studio','Mavi Kil Atölyesi','Glaze a small ceramic bowl and learn how color changes in the kiln. All materials are provided.','Küçük bir seramik kâseyi sırlayın ve fırında rengin nasıl değiştiğini öğrenin. Tüm malzemeler sağlanır.','Use the street-level entrance. The workshop has seated benches.','Sokak seviyesindeki girişi kullanın. Atölyede oturarak çalışılabilir.',1,11,'workshop',false,'published'),
  ('courtyard-cinema','courtyard','street-screen','Courtyard Cinema','Avlu Sineması','Watch a short film program in an open-air courtyard. Doors open half an hour before the screening.','Açık hava avlusunda kısa film seçkisi izleyin. Kapılar gösterimden yarım saat önce açılır.','The entrance is step-free. Films have open captions.','Giriş basamaksızdır. Filmlerde açık altyazı vardır.',1,19,'film',true,'published'),
  ('late-set','hill','civic-arts','Late Set Jazz','Gece Cazı','A small trio plays contemporary jazz in an intimate listening room.','Küçük bir üçlü, samimi bir dinleti salonunda çağdaş caz çalar.','There are twelve steps to the room and no lift.','Salona on iki basamakla çıkılır ve asansör yoktur.',2,20,'music',false,'published'),
  ('open-gallery','pier','civic-arts','Open Gallery','Açık Galeri','Explore a neighborhood exhibition of sculpture and color.','Renk ve heykel üzerine bir mahalle sergisini keşfedin.','The gallery is on the ground floor.','Galeri giriş katındadır.',3,14,'exhibition',false,'published'),
  ('small-screen','courtyard','street-screen','Short Films in the City','Kentte Kısa Filmler','Discover three short stories set around the waterfront.','Kıyı çevresinde geçen üç kısa öyküyü keşfedin.','Open captions and step-free seating are available.','Açık altyazı ve basamaksız oturma alanı vardır.',5,18,'film',true,'published'),
  ('hands-on','pier','civic-arts','Clay for Beginners','Başlangıç Seramiği','Try simple ceramic forms with guidance from the studio team.','Atölye ekibinin yardımıyla basit seramik formlar deneyin.','The workshop is accessible from the street.','Atölyeye sokak seviyesinden erişilebilir.',7,12,'workshop',false,'published'),
  ('gallery-preview','pier','civic-arts','Gallery Preview','Galeri Ön Gösterimi','Preview the next exhibition before public opening.','Sıradaki sergiyi halka açılmadan önce görün.','The gallery is on the ground floor.','Galeri giriş katındadır.',4,15,'exhibition',false,'draft'),
  ('screening-preview','courtyard','street-screen','Screening Preview','Gösterim Ön İzlemesi','An editorial preview of the next courtyard screening.','Sıradaki avlu gösteriminin editör ön izlemesi.','Open captions will be shown.','Açık altyazı gösterilecektir.',4,19,'film',true,'draft')
)
INSERT INTO events
SELECT id,venue,organizer,title_en,title_tr,summary_en,summary_tr,access_en,access_tr,
  (date_trunc('day',now() AT TIME ZONE 'Europe/Istanbul') + make_interval(days => day, hours => hour)) AT TIME ZONE 'Europe/Istanbul',
  (date_trunc('day',now() AT TIME ZONE 'Europe/Istanbul') + make_interval(days => day, hours => hour+2)) AT TIME ZONE 'Europe/Istanbul',
  category,captions,status
FROM examples;
