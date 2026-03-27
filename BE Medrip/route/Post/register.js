router.post('/register', async function(req, res){

     // Tạo user
     const newuser = new User();
     newuser.name = req.body.name
     newuser.email = req.body.email
     newuser.password = req.body.password
     try{
         const User = await newuser.save()
         res.send(User);
     }catch(err){
         res.status(400).send(err);
     }
})