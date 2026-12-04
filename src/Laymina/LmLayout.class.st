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
- **Each layout class shows itself.** `sampleSmall`, `sampleMedium` and `sampleLarge` answer graphs of about ten, a hundred and several hundred nodes, laid out with an instance of the class (`sampleLayout`). The graphs are built from data of the image (classes, packages) by the `private - demo` helpers I define once for all layouts. By default they are class hierarchies, or boxes of different heights for layouts that ignore edges (`usesEdges`); a subclass overrides a size when another graph shows it better (`LmTreeMapLayout class>>sampleSmall`: packages holding their classes). `sampleNested` puts small hierarchies in boxes, each laid out with an instance of the class, to show it inside a nested graph. Samples need no toolkit.
- Layouts are tolerant: they make a reasonable choice for graphs that do not fit them (a tree layout on a cyclic graph takes a spanning forest) and document it in their comment.

## Usage

1. A user creates a layout (`LmTreeLayout new`), sets parameters, and gives it to a container with `LmNodeContainer>>layout:`.
2. `LmLayoutEngine>>layOut:` sends `place:` once per container using it.
3. Tools read `parameters`, `layoutName` and `description`, or send `parametersOn:` with their own builder.
4. The layout studio (`LmLayoutStudioPresenter>>showSample`) draws `sampleSmall`, `sampleMedium`, `sampleLarge` or `sampleNested` of the chosen class and edits its layout.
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

{ #category : 'private - demo' }
LmLayout class >> blocClassesByPackage [
	"Answer the names of the Bloc packages, tests, examples and demos excluded, associated with their classes: more than a thousand classes."

	^ self classesByPackageNamed: self blocPackageNames
]

{ #category : 'private - demo' }
LmLayout class >> blocClassesInHierarchies [
	"Answer the classes of the Bloc package having a superclass or a subclass in it, sorted by name: several hundred."

	| classes inBloc |
	classes := 'Bloc' asPackage definedClasses asArray.
	inBloc := classes asIdentitySet.
	^ (classes select: [ :each |
		   (inBloc includes: each superclass) or: [ each subclasses anySatisfy: [ :subclass | inBloc includes: subclass ] ] ]) sorted: [
		  :a
		  :b | a name <= b name ]
]

{ #category : 'private - demo' }
LmLayout class >> blocPackageNames [
	"Answer the names of the Bloc packages of the image, tests, examples and demos excluded, sorted."

	^ (PackageOrganizer default packages
		   select: [ :each |
			   (each name beginsWith: 'Bloc') and: [
				   #( 'Test' 'Example' 'Demo' ) noneSatisfy: [ :word | each name includesSubstring: word ] ] ]
		   thenCollect: [ :each | each name ]) asArray sorted
]

{ #category : 'private - demo' }
LmLayout class >> boxExtentOf: aClass [
	"Answer the extent of a box showing the name of aClass, the higher the more methods it has."

	^ aClass name size * 7 + 12 @ (22 + (aClass methods size sqrt * 6) rounded)
]

{ #category : 'private - demo' }
LmLayout class >> classBoxesOf: aCollectionOfClasses [
	"Answer a graph of the classes without edges, each the higher the more methods it has."

	^ LmGraph new
		  nodes: aCollectionOfClasses extent: [ :each | self boxExtentOf: each ];
		  yourself
]

{ #category : 'private - demo' }
LmLayout class >> classHierarchyOf: aCollectionOfClasses [

	^ self classHierarchyOf: aCollectionOfClasses sizedBy: [ :each | self labelExtentOf: each ]
]

{ #category : 'private - demo' }
LmLayout class >> classHierarchyOf: aCollectionOfClasses sizedBy: aBlock [
	"Answer a graph of the classes, of the extents aBlock answers, with an edge from each class to its subclasses."

	| graph |
	graph := LmGraph new.
	graph nodes: aCollectionOfClasses extent: aBlock.
	graph edgesFrom: #superclass.
	^ graph
]

{ #category : 'private - demo' }
LmLayout class >> classesByPackageNamed: aCollectionOfNames [

	^ aCollectionOfNames asArray collect: [ :each |
		  each -> (each asPackage definedClasses asArray sorted: [ :a :b | a name <= b name ]) ]
]

{ #category : 'private - demo' }
LmLayout class >> classesReferencingEachOtherIn: aPackage [
	"Answer the classes of aPackage that reference, or are referenced by, another class of aPackage, sorted by name."

	| classes referenced |
	classes := aPackage definedClasses asArray sorted: [ :a :b | a name <= b name ].
	referenced := IdentitySet new.
	classes do: [ :each | referenced addAll: ((self referencedClassesOf: each) select: [ :other | other package == aPackage ]) ].
	^ classes select: [ :each |
		  (referenced includes: each) or: [ (self referencedClassesOf: each) anySatisfy: [ :other | other package == aPackage ] ] ]
]

{ #category : 'private - demo' }
LmLayout class >> collectionClasses [
	"Answer the classes of the Collection hierarchy defined in the Collections packages, sorted by name: about sixty."

	^ (Collection withAllSubclasses select: [ :each | each package name beginsWith: 'Collections' ]) asArray sorted: [ :a :b |
		  a name <= b name ]
]

{ #category : 'private - demo' }
LmLayout class >> collectionClassesByPackage [
	"Answer the names of the Collections packages, tests excluded, associated with their classes, sorted by name."

	^ self classesByPackageNamed: (PackageOrganizer default packages
		   select: [ :each | (each name beginsWith: 'Collections-') and: [ (each name includesSubstring: 'Test') not ] ]
		   thenCollect: [ :each | each name ]) asArray sorted
]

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

{ #category : 'private - demo' }
LmLayout class >> groupedClasses: aCollectionOfAssociations [
	"Answer a graph with a node per group (name -> classes) holding a node per class, padded to leave room for its label. Empty groups are left out: they would be leaves that are not classes."

	| graph groups |
	graph := LmGraph new.
	groups := (aCollectionOfAssociations reject: [ :each | each value isEmpty ]) asOrderedDictionary.
	graph
		nodes: groups keys
		extent: [ :each |
			each isString
				ifTrue: [ 0 @ 0 ]
				ifFalse: [ self labelExtentOf: each ] ]
		children: [ :each | groups at: each ifAbsent: [ #(  ) ] ].
	graph nodes do: [ :each | each isLeaf ifFalse: [ each padding: 18 ] ].
	^ graph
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

{ #category : 'private - demo' }
LmLayout class >> labelExtentOf: aClass [
	"Answer the extent of a box showing the name of aClass."

	^ aClass name size * 7 + 12 @ 22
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

{ #category : 'private - demo' }
LmLayout class >> layminaClassesByTag [
	"Answer the package tags of Laymina associated with their classes, sorted by name."

	| package |
	package := 'Laymina' asPackage.
	^ (package tags collect: [ :each | each name asString -> (each classes asArray sorted: [ :a :b | a name <= b name ]) ] as: Array)
		  sorted: [ :a :b | a key <= b key ]
]

{ #category : 'describing' }
LmLayout class >> layoutName [
	"Answer the name a user sees for my kind of layout."

	^ self subclassResponsibility
]

{ #category : 'private - demo' }
LmLayout class >> linkToItsSuperclass: aNode in: aGraph [
	"Add an edge to aNode from the node of the superclass of its class, when aGraph has one."

	| parentClass |
	parentClass := aNode model superclass.
	(aGraph includesModel: parentClass) ifTrue: [ aGraph addEdgeFromModel: parentClass toModel: aNode model ]
]

{ #category : 'private - demo' }
LmLayout class >> monticelloReferences [
	"Answer a graph of the classes of Monticello that reference each other, each a box of its name, with an edge from each class to each of them it references: about forty classes, with cycles and long edges."

	^ self
		  referenceGraphOf: (self classesReferencingEachOtherIn: 'Monticello' asPackage)
		  sizedBy: [ :each | self labelExtentOf: each ]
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

{ #category : 'private - demo' }
LmLayout class >> nestedSampleGroups [
	"Answer the boxes of my nested sample, as name -> classes, each group a small hierarchy."

	^ {
		  ('Collections' -> self tenCollectionClasses).
		  ('Numbers' -> {
			   Magnitude.
			   Number.
			   Integer.
			   Float.
			   Fraction.
			   ScaledDecimal.
			   Character }).
		  ('Streams' -> {
			   Stream.
			   PositionableStream.
			   ReadStream.
			   WriteStream.
			   ReadWriteStream }) }
]

{ #category : 'private - samples' }
LmLayout class >> newSample [
	"Answer a sample laid out by one of my instances, for my sample methods to fill."

	^ LmLayoutSample new
		  layoutClass: self;
		  yourself
]

{ #category : 'private - demo' }
LmLayout class >> notATreeGraph [
	"Answer a graph that is not a tree, to show the spanning forest tree layouts take: two roots (#a and #x), a node with two parents (#d, under #b and #c), a cycle (#e to #b), a loop (#c on itself) and nodes of different sizes."

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d #e #x #y ) extent: [ :each |
		(each = #c
			 ifTrue: [ 80 ]
			 ifFalse: [ 30 ]) @ 20 ].
	#( #( #a #b ) #( #a #c ) #( #b #d ) #( #c #d ) #( #b #e ) #( #e #b ) #( #c #c ) #( #x #y ) ) do: [ :each |
		graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'private - demo' }
LmLayout class >> packageDependencies [
	"Answer a graph of the Bloc packages with an edge from each package to each package it uses."

	| graph |
	graph := LmGraph new.
	graph nodes: self blocPackageNames extent: [ :each | each size * 7 + 12 @ 22 ].
	graph edgesToAll: [ :each | self packageNamesUsedBy: each asPackage ].
	^ graph
]

{ #category : 'private - samples' }
LmLayout class >> packageDependencyEdges [
	"Answer the edges of a directed graph with cycles: Bloc packages, each linked to the packages it uses."

	^ #( #( #Bloc #'Bloc-Layout' ) #( #Bloc #'Bloc-SVG' ) #( #Bloc #'Bloc-Text-Elements' ) #( #'Bloc-Alexandrie' #Bloc )
	     #( #'Bloc-Alexandrie' #'Bloc-Text' ) #( #'Bloc-Animation' #Bloc ) #( #'Bloc-DevTool' #Bloc ) #( #'Bloc-DevTool'
	        #'Bloc-Layout' ) #( #'Bloc-DevTool' #'Bloc-Text-Rope' ) #( #'Bloc-DragNDrop' #Bloc ) #( #'Bloc-DragNDrop'
	        #'Bloc-Animation' ) #( #'Bloc-Infinite' #Bloc ) #( #'Bloc-Infinite' #'Bloc-PullAndSlide' )
	     #( #'Bloc-Layout' #Bloc ) #( #'Bloc-PullAndSlide' #Bloc ) #( #'Bloc-SVG' #Bloc ) #( #'Bloc-SVG' #'Bloc-Text' )
	     #( #'Bloc-Spec2' #Bloc ) #( #'Bloc-Spec2' #'BlocHost-Morphic' ) #( #'Bloc-Text' #Bloc ) #( #'Bloc-Text-Elements'
	        #'Bloc-Text' ) #( #'Bloc-Text-Elements' #'Bloc-Text-Rope' ) #( #'Bloc-Text-Rope' #'Bloc-Text' )
	     #( #'BlocHost-Morphic' #Bloc ) #( #'BlocHost-OSWindow' #Bloc ) )
]

{ #category : 'private - demo' }
LmLayout class >> packageNamesUsedBy: aPackage [
	"Answer the names of the packages defining a class referenced by a method of aPackage, other than aPackage, sorted."

	^ (((aPackage methods flatCollect: [ :each | each referencedClasses ]) collect: [ :each | each package name ] as: Set)
		   copyWithout: aPackage name) asArray sorted
]

{ #category : 'private - samples' }
LmLayout class >> packagesSample [
	"Answer a sample of the dependencies of Bloc packages, a directed graph with a hub and cycles."

	^ self newSample
		  name: 'Package dependencies';
		  description: 'Bloc packages, each linked to the packages it uses: a hub and some cycles.';
		  edges: self packageDependencyEdges;
		  yourself
]

{ #category : 'describing' }
LmLayout class >> parametersOn: aBuilder [
	"Describe to aBuilder what a user can tune on my instances (see LmParameterBuilder): one message per parameter, whose answer is configured with a label, a default, a range or choices and a help. Subclasses send super first, so that inherited parameters come first."

	
]

{ #category : 'private - demo' }
LmLayout class >> referenceGraphOf: aCollectionOfClasses sizedBy: aBlock [
	"Answer a graph of the classes, of the extents aBlock answers, with an edge from each class to each of them it references."

	| graph |
	graph := LmGraph new.
	graph nodes: aCollectionOfClasses extent: aBlock.
	graph edgesToAll: [ :each | self referencedClassesOf: each ].
	^ graph
]

{ #category : 'private - demo' }
LmLayout class >> referencedClassesOf: aClass [
	"Answer the classes referenced by the methods of aClass and of its metaclass, other than aClass, sorted by name."

	^ ((aClass methods , aClass class methods flatCollect: [ :each | each referencedClasses ]) asSet reject: [ :each |
		   each == aClass ]) asArray sorted: [ :a :b | a name <= b name ]
]

{ #category : 'private - samples' }
LmLayout class >> ringEdges [
	"Answer the edges of a ring of the numbers 1 to 12 with two chords."

	^ ((1 to: 12) collect: [ :each |
		   {
			   each.
			   (each \\ 12 + 1) } ]) , #( #( 1 7 ) #( 3 9 ) )
]

{ #category : 'private - demo' }
LmLayout class >> ringOfTwelve [
	"Answer a ring of the numbers 1 to 12 with two chords."

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: 12) extent: [ :each | 30 @ 22 ].
	1 to: 12 do: [ :each | graph addEdgeFromModel: each toModel: each \\ 12 + 1 ].
	#( #( 1 7 ) #( 3 9 ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ graph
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

{ #category : 'private - demo' }
LmLayout class >> sampleGraphOf: aCollectionOfClasses [
	"Answer the graph my default samples show for aCollectionOfClasses: their hierarchy, each class a box of its name, or, when my instances do not use edges, boxes of different heights."

	^ self usesEdges
		  ifTrue: [ self classHierarchyOf: aCollectionOfClasses ]
		  ifFalse: [ self classBoxesOf: aCollectionOfClasses ]
]

{ #category : 'samples' }
LmLayout class >> sampleLarge [
	"Answer a graph of several hundred nodes, laid out with one of my instances."

	^ self sampleOn: (self sampleGraphOf: self blocClassesInHierarchies)
]

{ #category : 'private - demo' }
LmLayout class >> sampleLayout [
	"Answer the layout my samples use: my default instance; subclasses tune it for their samples."

	^ self instanceDefault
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
LmLayout class >> sampleMedium [
	"Answer a graph of about a hundred nodes, laid out with one of my instances."

	^ self sampleOn: (self sampleGraphOf: self collectionClasses)
]

{ #category : 'samples' }
LmLayout class >> sampleNested [
	"Answer a graph of boxes in a row, collections, numbers and streams, each holding some classes laid out with one of my instances; when my instances use edges, each class is linked to its subclasses."

	| graph |
	graph := self groupedClasses: self nestedSampleGroups.
	graph layout: (LmHorizontalLineLayout new
		 gap: 40;
		 alignment: #start;
		 yourself).
	graph nodes do: [ :each |
		each isLeaf
			ifTrue: [ self usesEdges ifTrue: [ self linkToItsSuperclass: each in: graph ] ]
			ifFalse: [ each layout: self sampleLayout ] ].
	^ graph
]

{ #category : 'samples' }
LmLayout class >> sampleNestedBoxes [

	<layoutSample>
	^ self nestedSample
]

{ #category : 'private - demo' }
LmLayout class >> sampleOn: aGraph [
	"Give aGraph the layout of my samples and answer it."

	aGraph layout: self sampleLayout.
	^ aGraph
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
LmLayout class >> sampleSmall [
	"Answer a small graph, a dozen nodes, laid out with one of my instances; subclasses answer one that shows them better."

	^ self sampleOn: (self sampleGraphOf: self tenCollectionClasses)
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

{ #category : 'private - demo' }
LmLayout class >> tenCollectionClasses [
	"Answer ten classes of the Collection hierarchy, forming a tree."

	^ {
		  Collection.
		  SequenceableCollection.
		  HashedCollection.
		  OrderedCollection.
		  ArrayedCollection.
		  Array.
		  String.
		  Set.
		  Dictionary.
		  IdentityDictionary }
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
LmLayout >> clusteredContainersBelow: aContainer [
	"Answer the containers below aContainer that I lay out together with it, as clusters, parents before their children: those reached through containers whose layout takes part in clusters, when I do too."

	| found |
	found := OrderedCollection new.
	self takesPartInClusters ifTrue: [ self addClustersBelow: aContainer to: found ].
	^ found
]

{ #category : 'resolving' }
LmLayout >> effectiveLayoutFor: aContainer [
	"I am the layout that places the children of aContainer."

	^ self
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
