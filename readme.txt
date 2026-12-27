Running arguments
------------------

The executable file takes 2 arguments:
- 1st argument represents the number of threads that will be created when rendering MANDELBROT/Julia fractals.
  The parameter should not be greater than CPU*4.
  By default, there are CPU-2 threads for CPU>2 and max CPU*4.
  The whole idea to have so much threads is that pixels outside the stable area are drawn first in threads and there are too few threads remaining to compute stable area pixels => we wish for more threads (ideally Core number) to compute this area and speed up things.
- the second parameter is boolean (0=false, 1=true) to show/hide the second form, used to save huge pictures (up to x35 zoom).

How to use the software
------------------------

The software starts by default with:
- rendering the Mandelbrot set;
- using 20000 iterations to establish the divergence (both Mandelbrot and Julia)

The c value for Mandelbrot runs between (-2,-2) -> (2,2) initially.
The c value for Julia is set by default at (-0.7, 0.27)
If you do not understand these parameters, read more on Wikipedia.

The default image size is 1000x1000 pixels.

Selecting Mandelbrot/Julia and clicking on Plot will render Mandelbrot/Julia with the default values stated above.
----------

Modifying the divergence iterations

Mandelbrot set:

A number of things will change:

- processing speed: the higher the iterations selected, the more time spent on deciding if the stable set is achieved. Goes slower with the form size.
- the palette can be changes from the radio buttons. Also a full color shift can be obtained without recalculation from the palette tracker.
Julia set:

- processing speed depends very much on the Form/image size.
- modifying iterations does not change the palette anymore 

-----
Zooming 

Both Mandelbrot and Julia may be zoomed, up to huge numbers until 1E+60 without pixelization.

To zoom, press SHIFT and select a rectangle with your mouse. Upon releasing the left mouse button, the selected area will zoom and will re-render with the selected area.

-------
Linking Mandelbrot and Julia

Mandelbrot and Julia sets are linked.
Right clicking on a Mandelbrot point will generate the corresponding Julia set.
Right clicking on the Julia set will show again the corresponding Mandelbrot image, the last rendered one.
Play with this feature to see its usage.

---------------
Saving (high-resolution) images

If the zoom selector is 1, the image saved will be the one seen on the screen.

It is possible to save high resolution images, by modifying the zoom selector (1->35).
At values >30, depending on the original resolution, it is possible to generate images so large that no image viewer will be able to read. Also the files may be very large (I have achieved 5GB file sizes in .BMP format) so be aware and play with this feature.

Computation time depends on your processor and the number of threads the program has been started with. It may take from hours to days to render the whole bitmap and save it. Good CPUs and SSD usage is strongly suggested for zooms >10.

-------------
Being informed of what happens

On the right side of the screen, a number of parameters are displayed while moving the mouse over images (both Mandelbrot and Julia). C numbers, pixels, zoom etc. These are self-explainable and they pertain to either the classic theory (c) or the image itself (pixels).

C variables may have LOTS of fraction digits, which cannot be displayed entirely, so only a number of fraction digits are displayed, but all digits are displayed if you hover with the mouse over the values.

Those values not displaying this hint could be displayed entirely and thus the hint was made obsolete/not displayed.

---

Multithreading, again

It is nice to spawn threads, lots of it.
And then, close them in a nicer manner, to avoid memory leaks.
Read docs on Google and see how they are created/destroyed in these source files.

The trick with these images created for Mandelbrot/Julia renders, is to divide the images in smaller ones, chinks of images, render them in parallel and finally assembling the whole stuff in the final image.

LE: did a series of executions with several number of threads on a default Mandelbrot set (1000x1000 px) @200000 iterations, with several thread numbers.

The results, on a i7/11th gen with 8 cores/16 logical processors, after huge optimisations of the code, make a render now under 20 seconds for 200000 iterations and supersampling + thin filament highlight.
I found there is an ideal of 28 threads to compute the image in the least of time. Why 28, when the CPU has 8 Phy cores/16 logical cores?

When rendering that default Mandelbrot set, the "heart" size is ~ 25% of the image width. Since all the other slices of the image are rendered quite fast, there is this 25% of the image being processed at the end by 25% of the CPUS, meaning ~7 cores in the case of 28 threads, which is very close to the number of physical cores available.

Since Lazarus does not differentiate between Physical and logical cores, I have set the upper limit to 200% of the total CPU number, where an ideal speed should be obtained at 150% threads of the total cores in the system.

The rendering may be improved by:
- Supersampling (adjacent pixels "bleed" colors;
- Thin filaments highlight (where the image shows those thin filaments, they are shown in more distinctive colors.
- Super smoothing, to get rid of those colored barriers.

The floating point math was expanded from Double, to Int64, then Double Double, then Quad Double, to achieve 265 floating point bits, leading to zooms up to 1E60 without pixelization. It is possible to go up to 1E1000 with special maths and external DLLs. Maybe in a future release.
---------
Netflix is nice

but I like more coding and optimizing code in the mean time.
This is why I code instead. (not always though, I still need playtime)

----------------------------------------
What you will learn (included, but not limited to):

- how to name your variables so you may get the gist of it instantly
- how to perform an optimization, even if for a particular case (the default Mandelbrot is optimized for symmetry on the X axis;
- how to write threaded applications without errors
- how to add Synchronization events for different tasks (I am using Synchronize to update progressBar positions and also to update chunks of the rendered image)
- how to write easily readable/findable code
- how to transform s**t into a whip and make it crack on Christmas (or Holy, doesn't matter)
- how to declare variables you WILL use, not letting any garbage behind)
- how to use boolean parameters to decide fast what to do, with local/global range
etc. You just need the will to see why each line of code sits where it sits.
- how to implement undo/redo stacks;
- how to work with a different math than +-/*, with much higher floating point precision.
