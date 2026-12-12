"
I am the root of Laymina layouts: an algorithm placing the sibling nodes of one level. A subclass implements `place:`, which takes an `LmLevel` and answers an `LmPlacement`, and describes itself on the class side with `layoutName`, `description` and `parametersOn:`.

```
   LmLevel (siblings + edges)  --place:-->  LmPlacement (positions, waypoints)
      a  b  c                               [a]
      a->b, a->c                           /   \
                                         [b]   [c]
```

## Examples

```
LmLayout exampleCollectionHierarchy.
LmTreeLayout exampleCollectionHierarchy
```

## Design Rationale

- A layout only holds parameters; the state of a computation lives in method temporaries or in a run object (`LmTreeLayoutRun`, `LmForceLayoutStepper`). One instance can therefore be shared by many containers, which is what layout inheritance does.
- Layouts see a single level: nesting, padding and edge routing are done by `LmLayoutEngine` and `LmRouter`, so each algorithm stays small.
- **Parameters are described to a builder.** A layout class sends one message per parameter to the `LmParameterBuilder` it receives in `parametersOn:` (`number:`, `choice:`, ...) and configures the `LmParameter` answered. `parameters` collects them with a plain builder. Each layout class sets its own defaults in its `initialize`, so a layout needs no builder (nor `Laymina-Spec2`) to be created; `LmLayoutParametersTest` checks that the defaults described and those set agree. A tool passes its own builder subclass to get something else from the same description (the layout studio of `Laymina-Spec2` gets editors), and the core does not know that tool.
- **Most layouts place nodes of a given extent.** A layout that decides the extents itself (`LmTreeMapLayout`) answers true to `sizesNodes`, and `boundsOfDescendantsOf:` and `extent` instead of `place:`; `LmLayoutEngine` then lays out the whole subtree of its container top-down, and the other layouts cannot use it on a level (`LmComponentsLayout`).
- **Each layout class shows itself.** Class-side methods marked `<layoutSample>` answer samples (`LmLayoutSample`): a graph written as literals, so the same in every image, and the parameters of the layout it illustrates. `samples` collects those of a class and of its superclasses below me; a class without samples of its own shows my general ones, boxes without edges and nested boxes. The graphs shared by several layouts (a small and a large class tree, a ring, a grid, package dependencies, Monticello references, a large generated graph) are built once by my `private - samples` helpers. Samples need no toolkit.
- Layouts are tolerant: they make a reasonable choice for graphs that do not fit them (a tree layout on a cyclic graph takes a spanning forest) and document it in their comment.

## Usage

1. A user creates a layout (`LmTreeLayout new`), sets parameters, and gives it to a container with `LmNodeContainer>>layout:`.
2. `LmLayoutEngine>>layOut:` sends `place:` once per container using it.
3. Tools read `parameters`, `layoutName` and `description`, or send `parametersOn:` with their own builder.
4. The layout studio (`LmLayoutStudioPresenter>>showSample`) draws the chosen sample of the chosen class and edits its layout.
5. `usesEdgesSatisfying:` (a block on `LmEdge`, not a parameter) restricts the edges I place the nodes with: `LmLayoutEngine>>layOutBottomUp:with:` gives me only the edges `usedEdgesOf:` answers, and the router still draws the others, without waypoints (Roassal's `userDefinedLines`).

Layouts are mutable through their parameter setters and are otherwise stateless.

## Invariants and Assumptions

- `place:` places every node of its level and never changes the level or its nodes.
"
Class {
	#name : 'LmLayout',
	#superclass : 'Object',
	#instVars : [
		'edgeFilter'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmLayout class >> description [
	"Answer one or two sentences telling a user what my kind of layout does."

	^ self subclassResponsibility
]

{ #category : 'examples' }
LmLayout class >> exampleCollectionHierarchy [
	"Inspect the result of my default instance laying out a small class hierarchy."

	<example>
	| graph |
	graph := LmGraph instanceCollectionHierarchy.
	graph layout: self instanceDefault.
	^ graph computeLayout inspect
]

{ #category : 'private - samples' }
LmLayout class >> gridEdges [
	"Answer the edges of a grid of 5 by 5 nodes, each linked to its right and lower neighbors."

	| edges |
	edges := OrderedCollection new.
	0 to: 4 do: [ :row |
		0 to: 4 do: [ :column |
			| node |
			node := row * 5 + column + 1.
			column < 4 ifTrue: [
				edges add: {
					node.
					(node + 1) } ].
			row < 4 ifTrue: [
				edges add: {
					node.
					(node + 5) } ] ] ].
	^ edges asArray
]

{ #category : 'private - samples' }
LmLayout class >> gridSample [
	"Answer a sample of a grid of 5 by 5 nodes, for the layouts placing nodes by the length of their edges."

	^ self newSample
		  name: 'Grid';
		  description: 'A grid of 5 by 5 nodes: a regular mesh that should unfold flat.';
		  edges: self gridEdges;
		  yourself
]

{ #category : 'instances' }
LmLayout class >> instanceDefault [
	"A layout with the default parameters; an abstract class answers its first concrete subclass."

	<sampleInstance>
	^ self isAbstract
		  ifTrue: [ (self allSubclasses reject: [ :each | each isAbstract ]) first new ]
		  ifFalse: [ self new ]
]

{ #category : 'testing' }
LmLayout class >> isAbstract [

	^ self == LmLayout
]

{ #category : 'private - samples' }
LmLayout class >> largeGraphEdges [
	"Answer the edges of a large sparse directed graph of 400 numbered nodes: a tree where node n hangs under node n // 3, plus 200 more edges between nodes chosen by a fixed pseudo-random sequence, some of them closing cycles. The same edges come every time."

	| edges seed |
	edges := OrderedCollection new.
	2 to: 400 do: [ :each |
		edges add: {
			(each // 3 max: 1).
			each } ].
	seed := 7.
	200 timesRepeat: [
		| from to |
		seed := seed * 1103515245 + 12345 \\ 2147483648.
		from := seed \\ 400 + 1.
		seed := seed * 1103515245 + 12345 \\ 2147483648.
		to := seed \\ 400 + 1.
		from = to ifFalse: [
			edges add: {
				from.
				to } ] ].
	^ edges asArray
]

{ #category : 'private - samples' }
LmLayout class >> largeHierarchyEdges [
	"Answer the edges of a tree of sixty nodes: classes of the Collection hierarchy, each linked to its subclasses."

	^ #( #( #Collection #SequenceableCollection ) #( #Collection #HashedCollection ) #( #Collection #Bag ) #( #Collection #CharacterSet )
	     #( #Collection #CharacterSetComplement ) #( #Collection #BitmapCharacterSet ) #( #Collection #WideCharacterSet )
	     #( #Collection #DoubleLinkedList ) #( #Collection #Heap ) #( #Collection #OrderedDictionary )
	     #( #Collection #SmallDictionary ) #( #Collection #StandardOrderedDictionary ) #( #SequenceableCollection
	        #ArrayedCollection ) #( #SequenceableCollection #Interval ) #( #SequenceableCollection #LinkedList )
	     #( #SequenceableCollection #OrderedCollection ) #( #ArrayedCollection #Array ) #( #ArrayedCollection #ByteArray )
	     #( #ArrayedCollection #DoubleByteArray ) #( #ArrayedCollection #DoubleWordArray ) #( #ArrayedCollection #Float32Array )
	     #( #ArrayedCollection #Float64Array ) #( #ArrayedCollection #IntegerArray ) #( #ArrayedCollection #SparseLargeTable )
	     #( #ArrayedCollection #String ) #( #ArrayedCollection #WordArray ) #( #Array #WeakArray ) #( #String #ByteString )
	     #( #String #Symbol ) #( #String #WideString ) #( #Symbol #ByteSymbol ) #( #Symbol #WideSymbol ) #( #SparseLargeTable
	        #SparseLargeArray ) #( #LinkedList #Stack ) #( #OrderedCollection #SortedCollection )
	     #( #OrderedCollection #WeakOrderedCollection ) #( #HashedCollection #Dictionary ) #( #HashedCollection #Set )
	     #( #Bag #IdentityBag ) #( #Dictionary #IdentityDictionary ) #( #Dictionary #KeyedTree ) #( #Dictionary #PluggableDictionary )
	     #( #Dictionary #WeakKeyDictionary ) #( #Dictionary #WeakValueDictionary ) #( #IdentityDictionary #WeakIdentityKeyDictionary )
	     #( #WeakValueDictionary #WeakIdentityValueDictionary ) #( #Set #IdentitySet ) #( #Set #PluggableSet )
	     #( #Set #WeakSet ) #( #WeakSet #WeakIdentitySet ) #( #OrderedDictionary #OrderedIdentityDictionary )
	     #( #SmallDictionary #SmallIdentityDictionary ) #( #StandardOrderedDictionary #StandardOrderedIdentityDictionary )
	     #( #StandardOrderedDictionary #OrderPreservingDictionary ) #( #StandardOrderedDictionary #OrderPreservingStringDictionary )
	     #( #OrderPreservingDictionary #OrderPreservingIdentityDictionary )
	     #( #OrderPreservingStringDictionary #OrderPreservingIdentityStringDictionary ) )
]

{ #category : 'private - samples' }
LmLayout class >> largeSample [
	"Answer a sample of a large sparse graph of 400 small nodes."

	^ self newSample
		  name: 'Large graph';
		  description: 'Four hundred small nodes: a tree with 200 more edges between nodes chosen by a fixed pseudo-random sequence.';
		  edges: self largeGraphEdges;
		  nodeExtent: 10 @ 10;
		  yourself
]

{ #category : 'private - samples' }
LmLayout class >> largeTreeSample [
	"Answer a sample of a tree of sixty classes of the Collection hierarchy."

	^ self newSample
		  name: 'Large tree';
		  description: 'Sixty classes of the Collection hierarchy, each linked to its subclasses: wide levels and long names.';
		  edges: self largeHierarchyEdges;
		  yourself
]

{ #category : 'describing' }
LmLayout class >> layoutName [
	"Answer the name a user sees for my kind of layout."

	^ self subclassResponsibility
]

{ #category : 'private - samples' }
LmLayout class >> monticelloEdges [
	"Answer the edges of a directed graph of 43 nodes and 79 edges with cycles: classes of Monticello, each linked to the classes it references."

	^ #( #( #MCAbstractMetadataFullReader #MCPackage ) #( #MCAbstractMetadataFullReader #MCWorkingCopy )
	     #( #MCAddition #MCRemoval ) #( #MCAncestry #MCVersionInfo ) #( #MCAncestry #MCVersionSorter )
	     #( #MCAncestry #MCWorkingAncestry ) #( #MCDictionaryRepository #MCVersionSorter )
	     #( #MCDirectoryRepository #MCReader ) #( #MCFileBasedRepository #MCDirectoryRepository )
	     #( #MCFileBasedRepository #MCVersionReader ) #( #MCLazyVersionInfo #MCFileBasedRepository )
	     #( #MCLazyVersionInfo #MCRepositoryGroup ) #( #MCLazyVersionInfo #MCWorkingAncestry )
	     #( #MCMczReader #MCPackage ) #( #MCMczReader #MCStReader ) #( #MCMczReader #MCVersionDependency )
	     #( #MCMczWriter #MCMczReader ) #( #MCMczWriter #MCStWriter ) #( #MCMultiPackageLoader #MCDefinitionIndex )
	     #( #MCPackage #MCSnapshot ) #( #MCPackage #MCWorkingCopy ) #( #MCPackageLoader #MCDependencySorter )
	     #( #MCPackageLoader #MCSnapshot ) #( #MCPatch #MCAddition ) #( #MCPatch #MCDefinitionIndex )
	     #( #MCPatch #MCModification ) #( #MCPatch #MCRemoval ) #( #MCPatcher #MCDefinitionIndex ) #( #MCPatcher #MCSnapshot )
	     #( #MCRemoval #MCAddition ) #( #MCRepository #MCRepositoryError ) #( #MCRepositoryGroup #MCCacheRepository )
	     #( #MCSnapshot #MCPackageLoader ) #( #MCSnapshot #MCPatch ) #( #MCStReader #MCDoItParser ) #( #MCStReader #MCSnapshot )
	     #( #MCStWriter #MCDependencySorter ) #( #MCStWriter #MCStReader ) #( #MCThreeWayMerger #MCAddition )
	     #( #MCThreeWayMerger #MCDefinitionIndex ) #( #MCThreeWayMerger #MCModification ) #( #MCThreeWayMerger #MCNoChangesException )
	     #( #MCThreeWayMerger #MCPackageLoader ) #( #MCThreeWayMerger #MCPatcher ) #( #MCThreeWayMerger #MCRemoval )
	     #( #MCThreeWayMerger #MCSnapshot ) #( #MCVersion #MCMczWriter ) #( #MCVersion #MCSnapshot ) #( #MCVersion #MCVersionInfo )
	     #( #MCVersion #MCVersionLoader ) #( #MCVersion #MCVersionMerger ) #( #MCVersionDependency #MCRepositoryGroup )
	     #( #MCVersionInfo #MCLazyVersionInfo ) #( #MCVersionInfo #MCRepositoryGroup ) #( #MCVersionLoader #MCMergeOrLoadWarning )
	     #( #MCVersionLoader #MCMultiPackageLoader ) #( #MCVersionLoader #MCPackageLoader ) #( #MCVersionLoader #MCVersionLoaderStopped )
	     #( #MCVersionLoader #MCVersionMerger ) #( #MCVersionMerger #MCMergeRecord ) #( #MCVersionMerger #MCMergeResolutionRequest )
	     #( #MCVersionMerger #MCNoChangesException ) #( #MCVersionMerger #MCThreeWayMerger ) #( #MCVersionReader #MCDirectoryRepository )
	     #( #MCVersionReader #MCSnapshot ) #( #MCVersionReader #MCVersion ) #( #MCWorkingAncestry #MCVersionInfo )
	     #( #MCWorkingCopy #MCPackage ) #( #MCWorkingCopy #MCPackageLoader ) #( #MCWorkingCopy #MCRepositoryGroup )
	     #( #MCWorkingCopy #MCSnapshot ) #( #MCWorkingCopy #MCVersion ) #( #MCWorkingCopy #MCVersionDependency )
	     #( #MCWorkingCopy #MCVersionInfo ) #( #MCWorkingCopy #MCWorkingAncestry ) #( #MonticelloBootstrap #MCDirectoryRepository )
	     #( #MonticelloBootstrap #MCMczReader ) #( #MonticelloBootstrap #MCMergeOrLoadWarning )
	     #( #MonticelloBootstrap #MCWorkingCopy ) )
]

{ #category : 'private - samples' }
LmLayout class >> monticelloSample [
	"Answer a sample of 43 Monticello classes referencing each other, a directed graph with many crossings and cycles."

	^ self newSample
		  name: 'Monticello references';
		  description: 'Forty-three classes of Monticello, each linked to the classes it references: many crossings and some cycles.';
		  edges: self monticelloEdges;
		  yourself
]

{ #category : 'private - samples' }
LmLayout class >> multigraphEdges [
	"Answer the messages between four parts of a system: requests and answers between the same two parts are parallel edges, a part sending to itself is a loop."

	^ #( #( 'Client' 'Server' ) #( 'Client' 'Server' ) #( 'Client' 'Server' ) #( 'Server' 'Client' ) #( 'Server' 'Client' )
	     #( 'Server' 'Cache' ) #( 'Server' 'Cache' ) #( 'Server' 'Database' ) #( 'Server' 'Database' ) #( 'Server' 'Database' )
	     #( 'Database' 'Database' ) #( 'Cache' 'Cache' ) #( 'Cache' 'Cache' ) )
]

{ #category : 'private - samples' }
LmLayout class >> multigraphSample [
	"Answer a sample of messages between four parts of a system: parallel edges, drawn side by side with their own ends, and loops."

	^ self newSample
		  name: 'Multigraph';
		  description:
			  'Messages between four parts of a system: parallel edges, drawn side by side (try the parallel edge ends of the graph), and loops.';
		  edges: self multigraphEdges;
		  nodeExtent: 70 @ 30;
		  graphParameters: { (#router -> (LmStraightRouter new
			    parallelEnds: #spread;
			    yourself)) };
		  yourself
]

{ #category : 'describing' }
LmLayout class >> namedLayoutClasses [
	"Answer the layout classes a user can choose, those answering a layoutName, sorted by that name."

	^ (LmLayout allSubclasses select: [ :each | each class includesSelector: #layoutName ]) asSortedCollection: [ :a :b |
		  a layoutName <= b layoutName ]
]

{ #category : 'private - samples' }
LmLayout class >> nestedSample [
	"Answer a sample of three boxes in a row, collections, numbers and streams, each holding a small class hierarchy laid out by one of my instances; when my instances use edges, each class is linked to its subclasses."

	^ self newSample
		  name: 'Nested boxes';
		  description: 'Three boxes in a row, each holding a small class hierarchy laid out with this layout.';
		  nodes: #( 'Collections' 'Numbers' 'Streams' );
		  boxes: {
			  (#Collections
			   ->
				   #( #Collection #SequenceableCollection #HashedCollection #OrderedCollection #ArrayedCollection #Array #String #Set #Dictionary
				      #IdentityDictionary )).
			  ('Numbers' -> #( #Magnitude #Number #Integer #Float #Fraction #ScaledDecimal #Character )).
			  ('Streams' -> #( #Stream #PositionableStream #ReadStream #WriteStream #ReadWriteStream )) };
		  edges: (self usesEdges
			   ifTrue: [
				   self smallHierarchyEdges
				   , #( #( #Magnitude #Number ) #( #Magnitude #Character ) #( #Number #Integer ) #( #Number #Float ) #( #Number #Fraction )
					      #( #Fraction #ScaledDecimal ) #( #Stream #PositionableStream ) #( #PositionableStream #ReadStream )
					      #( #PositionableStream #WriteStream ) #( #WriteStream #ReadWriteStream ) ) ]
			   ifFalse: [ #(  ) ]);
		  layoutClass: LmHorizontalLineLayout;
		  parameters: {
			  (#gap -> 40).
			  (#alignment -> #start) };
		  boxLayoutClass: self parameters: #(  );
		  yourself
]

{ #category : 'private - samples' }
LmLayout class >> newSample [
	"Answer a sample laid out by one of my instances, for my sample methods to fill."

	^ LmLayoutSample new
		  layoutClass: self;
		  yourself
]

{ #category : 'private - samples' }
LmLayout class >> notATreeSample [
	"Answer a sample of a graph that is not a tree: two roots, a node with two parents, a cycle and a loop."

	^ self newSample
		  name: 'Not a tree';
		  description:
			  'Two roots, a node with two parents, a cycle and a loop: a tree layout draws a spanning forest, each node under its first parent.';
		  edges: #( #( #a #b ) #( #a #c ) #( #b #d ) #( #c #d ) #( #b #e ) #( #e #b ) #( #c #c ) #( #x #y ) );
		  extents: #( #( #c 80 20 ) );
		  yourself
]

{ #category : 'private - samples' }
LmLayout class >> packageDependencyEdges [
	"Answer the edges of a directed graph with cycles: the thirty Bloc packages, each linked to the packages it uses."

	^ #( #( #Bloc #'Bloc-Layout' ) #( #Bloc #'Bloc-SVG' ) #( #Bloc #'Bloc-Text-Elements' ) #( #'Bloc-Alexandrie' #Bloc )
	     #( #'Bloc-Alexandrie' #'Bloc-Text' ) #( #'Bloc-Alexandrie-SVG' #'Bloc-SVG' ) #( #'Bloc-Animation' #Bloc )
	     #( #'Bloc-ColorPicker' #Bloc ) #( #'Bloc-ColorPicker' #'Bloc-Layout' ) #( #'Bloc-ColorPicker' #'Bloc-Text-Elements' )
	     #( #'Bloc-CommandApplier' #Bloc ) #( #'Bloc-DevTool' #Bloc ) #( #'Bloc-DevTool' #'Bloc-Layout' )
	     #( #'Bloc-DevTool' #'Bloc-Text-Elements' ) #( #'Bloc-DevTool' #'Bloc-Text-Rope' ) #( #'Bloc-DragNDrop' #Bloc )
	     #( #'Bloc-DragNDrop' #'Bloc-Animation' ) #( #'Bloc-DragNDrop' #'Bloc-Layout' ) #( #'Bloc-DragNDrop' #'Bloc-Text-Elements' )
	     #( #'Bloc-FocusFinder' #Bloc ) #( #'Bloc-Infinite' #Bloc ) #( #'Bloc-Infinite' #'Bloc-Layout' )
	     #( #'Bloc-Infinite' #'Bloc-PullAndSlide' ) #( #'Bloc-Layout' #Bloc ) #( #'Bloc-LayoutZoomable' #Bloc )
	     #( #'Bloc-LayoutZoomable' #'Bloc-Animation' ) #( #'Bloc-LayoutZoomable' #'Bloc-Layout' )
	     #( #'Bloc-Overlay' #Bloc ) #( #'Bloc-PharoExtensions' #Bloc ) #( #'Bloc-PullAndSlide' #Bloc )
	     #( #'Bloc-Rules' #Bloc ) #( #'Bloc-SVG' #Bloc ) #( #'Bloc-SVG' #'Bloc-Text' ) #( #'Bloc-SVG' #'Bloc-Text-Elements' )
	     #( #'Bloc-SVG' #'Bloc-Text-Rope' ) #( #'Bloc-Scalable' #Bloc ) #( #'Bloc-Scripter' #Bloc ) #( #'Bloc-Scripter'
	        #'Bloc-Layout' ) #( #'Bloc-Simulation' #Bloc ) #( #'Bloc-Spec2' #Bloc ) #( #'Bloc-Spec2' #'Bloc-Layout' )
	     #( #'Bloc-Spec2' #'BlocHost-Morphic' ) #( #'Bloc-Text' #Bloc ) #( #'Bloc-Text-Elements' #Bloc )
	     #( #'Bloc-Text-Elements' #'Bloc-Text' ) #( #'Bloc-Text-Elements' #'Bloc-Text-Rope' )
	     #( #'Bloc-Text-Rope' #Bloc ) #( #'Bloc-Text-Rope' #'Bloc-Text' ) #( #'BlocHost-Morphic' #Bloc )
	     #( #'BlocHost-OSWindow' #Bloc ) )
]

{ #category : 'private - samples' }
LmLayout class >> packagesSample [
	"Answer a sample of the dependencies of the thirty Bloc packages, a directed graph with a hub, cycles and four packages linked to none."

	^ self newSample
		  name: 'Package dependencies';
		  description:
			  'Thirty Bloc packages, each linked to the packages it uses: a hub, some cycles and four packages without dependencies.';
		  nodes: #( #Bloc #'Bloc-Alexandrie' #'Bloc-Alexandrie-Exporter' #'Bloc-Alexandrie-SVG' #'Bloc-Animation' #'Bloc-ColorPicker'
			     #'Bloc-CommandApplier' #'Bloc-DevTool' #'Bloc-Display' #'Bloc-DragNDrop' #'Bloc-FocusFinder' #'Bloc-Infinite'
			     #'Bloc-Layout' #'Bloc-Layout-Resizer' #'Bloc-LayoutZoomable' #'Bloc-Overlay' #'Bloc-PharoExtensions'
			     #'Bloc-PullAndSlide' #'Bloc-Rules' #'Bloc-SVG' #'Bloc-Scalable' #'Bloc-Scripter' #'Bloc-Simulation' #'Bloc-Spec2'
			     #'Bloc-Text' #'Bloc-Text-Elements' #'Bloc-Text-Rope' #'BlocHost-Morphic' #'BlocHost-OSWindow' #'BlocHost-OSWindow-SDL2' );
		  edges: self packageDependencyEdges;
		  yourself
]

{ #category : 'describing' }
LmLayout class >> parametersOn: aBuilder [
	"Describe to aBuilder what a user can tune on my instances (see LmParameterBuilder): one message per parameter, whose answer is configured with a label, a default, a range or choices and a help. Subclasses send super first, so that inherited parameters come first."

	
]

{ #category : 'private - samples' }
LmLayout class >> ringEdges [
	"Answer the edges of a ring of the numbers 1 to 12 with two chords."

	^ ((1 to: 12) collect: [ :each |
		   {
			   each.
			   (each \\ 12 + 1) } ]) , #( #( 1 7 ) #( 3 9 ) )
]

{ #category : 'private - samples' }
LmLayout class >> ringSample [
	"Answer a sample of the numbers 1 to 12 in a ring with two chords, for the layouts that draw rings."

	^ self newSample
		  name: 'Ring';
		  description: 'The numbers 1 to 12 in a ring with two chords.';
		  edges: self ringEdges;
		  yourself
]

{ #category : 'samples' }
LmLayout class >> sampleBoxes [

	<layoutSample>
	^ self newSample
		  name: 'Twelve boxes';
		  description: 'Twelve boxes of different widths and heights, without edges.';
		  nodes: (1 to: 12) asArray;
		  extents: ((1 to: 12) collect: [ :each |
			   {
				   each.
				   (each * 37 \\ 60 + 20).
				   (each * 23 \\ 40 + 15) } ]);
		  yourself
]

{ #category : 'samples' }
LmLayout class >> sampleManyBoxes [

	<layoutSample>
	^ self newSample
		  name: 'Sixty boxes';
		  description: 'Sixty boxes of different widths and heights, without edges.';
		  nodes: (1 to: 60) asArray;
		  extents: ((1 to: 60) collect: [ :each |
			   {
				   each.
				   (each * 37 \\ 60 + 15).
				   (each * 23 \\ 40 + 10) } ]);
		  yourself
]

{ #category : 'samples' }
LmLayout class >> sampleNestedBoxes [

	<layoutSample>
	^ self nestedSample
]

{ #category : 'samples' }
LmLayout class >> sampleSelectors [
	"Answer the selectors of my samples, class-side methods marked <layoutSample>, mine and those of my superclasses below LmLayout, sorted. When there is none, answer the general samples of LmLayout, which only use the sizes of the nodes."

	| selectors |
	selectors := ((self withAllSuperclasses copyUpTo: LmLayout) flatCollect: [ :each | self sampleSelectorsOf: each class ]) asSet.
	selectors ifEmpty: [ selectors := self sampleSelectorsOf: LmLayout class ].
	^ selectors asArray sorted
]

{ #category : 'private - samples' }
LmLayout class >> sampleSelectorsOf: aMetaclass [

	^ aMetaclass methods select: [ :each | each hasPragmaNamed: #layoutSample ] thenCollect: [ :each | each selector ]
]

{ #category : 'samples' }
LmLayout class >> samples [
	"Answer my samples, each a new LmLayoutSample telling which graph and which parameters show my instances well, the smallest first."

	^ (self sampleSelectors collect: [ :each | self perform: each ]) sorted: [ :a :b |
		  a nodeCount < b nodeCount or: [ a nodeCount = b nodeCount and: [ a name <= b name ] ] ]
]

{ #category : 'private - samples' }
LmLayout class >> smallHierarchyEdges [
	"Answer the edges of a small tree: ten classes of the Collection hierarchy, each linked to its subclasses."

	^ #( #( #Collection #SequenceableCollection ) #( #Collection #HashedCollection ) #( #SequenceableCollection
	        #OrderedCollection ) #( #SequenceableCollection #ArrayedCollection ) #( #ArrayedCollection #Array )
	     #( #ArrayedCollection #String ) #( #HashedCollection #Set ) #( #HashedCollection #Dictionary )
	     #( #Dictionary #IdentityDictionary ) )
]

{ #category : 'private - samples' }
LmLayout class >> smallTreeSample [
	"Answer a sample of a small tree, ten classes of the Collection hierarchy."

	^ self newSample
		  name: 'Small tree';
		  description: 'Ten classes of the Collection hierarchy, each linked to its subclasses.';
		  edges: self smallHierarchyEdges;
		  yourself
]

{ #category : 'private - samples' }
LmLayout class >> twoClustersSample [
	"Answer a sample of two dense groups joined by one edge, for the layouts placing nodes by the length of their edges."

	^ self newSample
		  name: 'Two clusters';
		  description: 'Two dense groups joined by a single bridge edge: each group should stay together.';
		  edges:
			  #( #( #a1 #a2 ) #( #a1 #a3 ) #( #a1 #a4 ) #( #a2 #a3 ) #( #a2 #a5 ) #( #a3 #a4 ) #( #a4 #a5 ) #( #a5 #a1 ) #( #b1 #b2 )
			     #( #b1 #b3 ) #( #b2 #b3 ) #( #b2 #b4 ) #( #b3 #b5 ) #( #b4 #b5 ) #( #b5 #b1 ) #( #b4 #b1 ) #( #a5 #b1 ) );
		  yourself
]

{ #category : 'describing' }
LmLayout class >> usesEdges [
	"Answer whether my instances use the edges to place the nodes; those that do not only look at their sizes and order."

	^ true
]

{ #category : 'private' }
LmLayout >> addClustersBelow: aContainer to: aCollection [

	aContainer children do: [ :each |
		(each isLeaf not and: [ each effectiveLayout takesPartInClusters ]) ifTrue: [
			aCollection add: each.
			self addClustersBelow: each to: aCollection ] ]
]

{ #category : 'placing' }
LmLayout >> boundsOfDescendantsOf: aContainer from: aPreviousResult into: aResult [
	"Answer the bounds of every node below aContainer, each relative to its parent, when I decide the extents of the nodes (sizesNodes). aPreviousResult, or nil, is the result to stay close to; aResult is the one being filled, where I may keep what a later layout from it needs."

	^ self subclassResponsibility
]

{ #category : 'placing' }
LmLayout >> clusteredContainersBelow: aContainer [
	"Answer the containers below aContainer that I lay out together with it, as clusters, parents before their children: those reached through containers whose layout takes part in clusters, when I do too."

	| found |
	found := OrderedCollection new.
	self takesPartInClusters ifTrue: [ self addClustersBelow: aContainer to: found ].
	^ found
]

{ #category : 'accessing' }
LmLayout >> contentBoundsOf: aPlacement [
	"Answer the area aPlacement takes, which its container grows around (with its padding): the rectangle enclosing its nodes and waypoints."

	^ aPlacement bounds
]

{ #category : 'testing' }
LmLayout >> drawsNodesAsCircles [
	"Answer whether the nodes I place are drawn as circles inscribed in their bounds (a circle packing) instead of boxes."

	^ false
]

{ #category : 'resolving' }
LmLayout >> effectiveLayoutFor: aContainer [
	"I am the layout that places the children of aContainer."

	^ self
]

{ #category : 'testing' }
LmLayout >> isRadial [
	"Answer whether I put the nodes on circles around a root, so that their edges go along the rays from that root (LmLinkRouter)."

	^ false
]

{ #category : 'placing' }
LmLayout >> laidOutExtent [
	"Answer the extent of what I laid out, when I size the nodes (sizesNodes), after boundsOfDescendantsOf:from:into:."

	^ self subclassResponsibility
]

{ #category : 'testing' }
LmLayout >> layerAxis [
	"Answer the unit vector across my layers (0 @ 1 when layers are rows, 1 @ 0 when they are columns), along which curved edges should leave and reach their bends, or nil when I do not lay nodes out in layers."

	^ nil
]

{ #category : 'private' }
LmLayout >> offsetOf: aSize in: aRoom aligned: aSymbol [
	"Answer where something of aSize starts in aRoom when aligned at its #start, #center or #end."

	aSymbol = #start ifTrue: [ ^ 0 ].
	aSymbol = #end ifTrue: [ ^ aRoom - aSize ].
	^ aRoom - aSize / 2
]

{ #category : 'placing' }
LmLayout >> place: aLevel [
	"Answer an LmPlacement giving a position to each node of aLevel. I never change aLevel nor its nodes."

	^ self subclassResponsibility
]

{ #category : 'placing' }
LmLayout >> placeClustered: aClusteredLevel [
	"Answer an LmClusteredPlacement of the members of aClusteredLevel, placed as one level, with each cluster around its members and subclusters, padding included."

	^ LmClusteredPlacement placement: (self place: aClusteredLevel level) clusters: aClusteredLevel
]

{ #category : 'randomness' }
LmLayout >> reseed [
	"Take another seed, so that a layout depending on chance draws another drawing next time; layouts not depending on chance do nothing."

	
]

{ #category : 'testing' }
LmLayout >> showsEdges [
	"Answer whether the edges joining two nodes below the container I lay out are drawn. LmLayoutEngine gives the others no route."

	^ true
]

{ #category : 'testing' }
LmLayout >> sizesNodes [
	"Answer whether I decide the extents of the nodes I place, top-down, instead of placing nodes of a given extent. Such a layout answers boundsOfDescendantsOf: and extent; LmLayoutEngine then gives it the whole subtree of its container."

	^ false
]

{ #category : 'testing' }
LmLayout >> takesPartInClusters [
	"Answer whether the containers I lay out may be clusters of the container above them, laid out with it as one drawing."

	^ false
]

{ #category : 'accessing' }
LmLayout >> usedEdgesOf: aCollection [
	"Answer the edges of aCollection I place the nodes with."

	^ edgeFilter ifNil: [ aCollection ] ifNotNil: [ aCollection select: edgeFilter ]
]

{ #category : 'accessing' }
LmLayout >> usesEdgesSatisfying: aBlock [
	"Place the nodes with only the edges (LmEdge) for which aBlock answers true: the other edges do not move the nodes, but are still drawn (Roassal's userDefinedLines). Without it, I use all the edges."

	edgeFilter := aBlock
]
